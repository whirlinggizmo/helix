"""Prevents this machine's screen from blanking or powering off while a headed run uses it (--headed): a blanked or powered-off monitor
doesn't have a vertical blank to pace frames by and a browser may throttle a page it can't display, so a frame time taken then is wrong,
and a locked session hides the windows.

For the run, on each system the tools run headed on:
- Linux under X11: X's screen saver and power management off (xset) and the monitor woken; XFCE's power manager, when it runs, in its
  presentation mode, as it applies its own blanking over xset's; GNOME's idle delay 0, when a GNOME daemon runs. Each setting is restored
  afterwards, also when the run fails.
- Windows: the process requests that the display and the system stay on (SetThreadExecutionState), which Windows releases as the run
  ends, so the settings remain unchanged.
- macOS: caffeinate prevents the display and the system from sleeping while the process lives, and is stopped as the run ends.
A locked session refuses the run, as its windows would be behind the lock (logind's LockedHint, Windows' LogonUI). For a run that isn't
headed it doesn't do anything. Imported by the tools, not run. Standard library only."""
from contextlib import contextmanager
import os
import re
import subprocess
import sys


def _run(*command):
    """A command's output, or None when it fails or isn't there."""
    try:
        done = subprocess.run(command, capture_output=True, text=True)
    except OSError:
        return None
    return done.stdout if done.returncode == 0 else None


def _running(*names):
    """Whether a process of one of these names runs."""
    out = _run('ps', '-eo', 'comm') or ''
    return any(line.strip() in names for line in out.splitlines())


def locked():
    """Whether this user's graphical session is locked: logind's LockedHint, or Windows' lock screen (LogonUI) running."""
    if sys.platform == 'win32':
        return 'LogonUI.exe' in (_run('tasklist', '/fi', 'imagename eq LogonUI.exe', '/nh') or '')
    sessions = _run('loginctl', 'list-sessions', '--no-legend') or ''
    for line in sessions.splitlines():
        parts = line.split()
        if len(parts) >= 3 and parts[2] == os.environ.get('USER'):
            hint = _run('loginctl', 'show-session', parts[0], '-p', 'LockedHint', '-p', 'Type') or ''
            if 'Type=x11' in hint or 'Type=wayland' in hint:
                return 'LockedHint=yes' in hint
    return False


@contextmanager
def kept_on(headed):
    """Prevents the screen from blanking or powering off for the run within, when headed; restores each setting after it."""
    if not headed:
        yield
        return
    if locked():
        sys.exit('screen_power: the session is locked, so a headed run\'s windows would be behind the lock: unlock it, or run headless')
    if sys.platform == 'win32':
        yield from _windows()
        return
    if sys.platform == 'darwin':
        yield from _mac()
        return
    if not os.environ.get('DISPLAY'):
        yield
        return
    query = _run('xset', 'q') or ''
    saver = re.search(r'prefer blanking:\s+(\w+).*?timeout:\s+(\d+)\s+cycle:\s+(\d+)', query, re.S)
    dpms = re.search(r'Standby:\s+(\d+)\s+Suspend:\s+(\d+)\s+Off:\s+(\d+)\s+DPMS is (\w+)', query, re.S)
    xfce = _running('xfce4-power-man', 'xfce4-power-manager')
    presentation = _run('xfconf-query', '-c', 'xfce4-power-manager', '-p', '/xfce4-power-manager/presentation-mode') if xfce else None
    gnome = _running('gsd-power', 'gnome-shell', 'gnome-screensaver')
    idle = _run('gsettings', 'get', 'org.gnome.desktop.session', 'idle-delay') if gnome else None
    try:
        if xfce:
            _run('xfconf-query', '-c', 'xfce4-power-manager', '-p', '/xfce4-power-manager/presentation-mode', '-n', '-t', 'bool', '-s', 'true')
        if gnome and idle is not None:
            _run('gsettings', 'set', 'org.gnome.desktop.session', 'idle-delay', '0')
        _run('xset', 'dpms', 'force', 'on')
        _run('xset', 's', 'off')
        _run('xset', 's', 'reset')
        _run('xset', '-dpms')
        yield
    finally:
        if saver:
            _run('xset', 's', saver.group(2), saver.group(3))
            _run('xset', 's', 'blank' if saver.group(1) == 'yes' else 'noblank')
        if dpms:
            _run('xset', 'dpms', dpms.group(1), dpms.group(2), dpms.group(3))
            _run('xset', '+dpms' if dpms.group(4) == 'Enabled' else '-dpms')
        if xfce:
            if presentation is None:
                _run('xfconf-query', '-c', 'xfce4-power-manager', '-p', '/xfce4-power-manager/presentation-mode', '-r')
            else:
                _run('xfconf-query', '-c', 'xfce4-power-manager', '-p', '/xfce4-power-manager/presentation-mode', '-s', presentation.strip())
        if gnome and idle is not None:
            _run('gsettings', 'set', 'org.gnome.desktop.session', 'idle-delay', idle.split()[-1])



def _windows():
    """Requests that Windows' display and system stay on while the run lasts, and releases them after it."""
    import ctypes
    continuous, system, display = 0x80000000, 0x00000001, 0x00000002
    ctypes.windll.kernel32.SetThreadExecutionState(continuous | system | display)
    try:
        yield
    finally:
        ctypes.windll.kernel32.SetThreadExecutionState(continuous)


def _mac():
    """Prevents a Mac's display and system from sleeping while the run lasts (caffeinate), and stops caffeinate after."""
    try:
        awake = subprocess.Popen(['caffeinate', '-d', '-i', '-w', str(os.getpid())])
    except OSError:
        awake = None
    try:
        yield
    finally:
        if awake is not None:
            awake.terminate()


if __name__ == '__main__':
    import cli
    cli.module(__doc__)
