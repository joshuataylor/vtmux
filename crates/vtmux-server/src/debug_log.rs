//! A lightweight append-only debug log for the server (GitHub issue #9).
//!
//! Enabled by `-v`/`-vv` or `VTMUX_LOG=<path>` on the client that starts
//! the server. When disabled, [`Server::debug_log`] is `None` and the
//! `log!` macro in this module turns into a single `Option::is_some` check.
//!
//! SIGUSR2 toggles the `enabled` flag on a configured log; a server that
//! was started without `-v` or `VTMUX_LOG` has no log at all and SIGUSR2
//! is caught and ignored, as before, so tests that spray SIGUSR2
//! (`crates/vtmux/tests/upgrade.rs`) stay well-behaved and no stray log
//! file is created.

use std::fmt;
use std::fs::{File, OpenOptions};
use std::io::{BufWriter, Write as _};
use std::path::{Path, PathBuf};
use std::time::{SystemTime, UNIX_EPOCH};

/// A buffered line writer; opens the file lazily on the first write so a
/// `-v` run that logs nothing does not touch the filesystem.
pub struct DebugLog {
    path: PathBuf,
    file: Option<BufWriter<File>>,
    enabled: bool,
}

impl DebugLog {
    /// Point at `path` and start enabled.
    #[must_use]
    pub fn new(path: PathBuf) -> Self {
        Self {
            path,
            file: None,
            enabled: true,
        }
    }

    /// Flip the `enabled` flag (SIGUSR2). Returns the new state.
    pub fn toggle(&mut self) -> bool {
        self.enabled = !self.enabled;
        self.enabled
    }

    /// Whether writes land in the file.
    #[must_use]
    pub fn enabled(&self) -> bool {
        self.enabled
    }

    /// The configured file; for tests and `show-messages`-style reporting.
    #[must_use]
    pub fn path(&self) -> &Path {
        &self.path
    }

    /// Write one timestamped line. Opens (and creates/appends to) the file
    /// on the first call. I/O errors are swallowed: the debug log must
    /// never take down the server.
    pub fn log(&mut self, args: fmt::Arguments<'_>) {
        if !self.enabled {
            return;
        }
        if self.file.is_none() {
            let Ok(f) = OpenOptions::new()
                .create(true)
                .append(true)
                .open(&self.path)
            else {
                self.enabled = false;
                return;
            };
            self.file = Some(BufWriter::new(f));
        }
        let Some(w) = self.file.as_mut() else { return };
        let ts = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap_or_default();
        let _ = writeln!(w, "{}.{:06} {}", ts.as_secs(), ts.subsec_micros(), args);
        let _ = w.flush();
    }
}

impl fmt::Debug for DebugLog {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.debug_struct("DebugLog")
            .field("path", &self.path)
            .field("enabled", &self.enabled)
            .field("open", &self.file.is_some())
            .finish()
    }
}

/// `log!(server, "fmt", args...)`: zero cost when `server.debug_log` is
/// `None` (one `Option` check and a dead branch).
macro_rules! log {
    ($server:expr, $($arg:tt)*) => {
        if let Some(log) = $server.debug_log.as_mut() {
            log.log(format_args!($($arg)*));
        }
    };
}
pub(crate) use log;

#[cfg(test)]
mod tests {
    use super::DebugLog;
    use std::io::Read as _;

    fn tmp(name: &str) -> std::path::PathBuf {
        let p = std::path::Path::new("/tmp").join(format!(
            "vtmux-dlog-{}-{}-{:?}",
            name,
            std::process::id(),
            std::thread::current().id()
        ));
        let _ = std::fs::remove_file(&p);
        p
    }

    #[test]
    fn lazy_open_and_toggle() {
        let p = tmp("basic");
        let mut log = DebugLog::new(p.clone());
        assert!(log.enabled());
        // Not open yet, so no file exists.
        assert!(!p.exists());
        log.log(format_args!("hello world"));
        assert!(p.exists());
        // Toggle off: writes are dropped.
        assert!(!log.toggle());
        log.log(format_args!("while disabled"));
        // Toggle back on.
        assert!(log.toggle());
        log.log(format_args!("back on"));
        drop(log);
        let mut body = String::new();
        std::fs::File::open(&p)
            .unwrap()
            .read_to_string(&mut body)
            .unwrap();
        assert!(body.contains("hello world"), "{body}");
        assert!(body.contains("back on"), "{body}");
        assert!(!body.contains("while disabled"), "{body}");
        let _ = std::fs::remove_file(&p);
    }
}
