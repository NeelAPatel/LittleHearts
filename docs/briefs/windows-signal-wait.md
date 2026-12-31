# Brief: replace the two 200 ms polling timers (Windows)

File: `windows/LittleHearts/App.xaml.cs` only.

`quitTimer` and `activationTimer` wake the app every 200 ms to call `WaitOne(0)` on named `EventWaitHandle`s.
Replace both with `ThreadPool.RegisterWaitForSingleObject` (Timeout.Infinite, `executeOnlyOnce: false`), keeping the
returned `RegisteredWaitHandle`.

- The callback runs on a pool thread: marshal to the UI with `dispatcherQueue.TryEnqueue`.
- Ignore a queued callback once `shuttingDown` is true (the panel may be closed).
- `Unregister(null)` both registrations in `ShutdownAsync`, before the events are disposed.
- Keep the `LITTLEHEARTS_INSTALLED_BUILD` guards and register at the same places the timers started.
- Leave the DEBUG quit-file timer and PanelWindow alone. No other changes, no commit.
