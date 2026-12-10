# Next Meeting for Mac

See your next meeting and a countdown in the macOS menu bar.

## Install from GitHub

You’ll need access to this private repository, macOS 14 or later, and Xcode. If you just installed Xcode, open it once to finish setup.

In Terminal, run:

```sh
git clone https://github.com/markbangerter/next-meeting-mac.git
cd next-meeting-mac
./scripts/build.sh
open "dist/Next Meeting.app"
```

The script runs the tests and builds the app for Apple silicon and Intel. No paid Apple Developer account, signing certificate, or notarization setup is needed to build and run it yourself.

When macOS asks, allow Calendar access. macOS calls the permission **Full Access**, but Next Meeting only reads events.

## Choose your calendars

Click the menu bar item and select **Choose Calendars**. Check the ones you want, then click **Apply**. Use **Hide meeting title** if you only want the countdown on screen.

If your Google calendar is missing, turn on **Calendars** for that account in **System Settings → Internet Accounts**. You can keep using Google Calendar in your browser; you don’t have to open the Apple Calendar app.

Next Meeting shows the earliest upcoming timed event in the next 14 days and skips declined, canceled, and all-day events. Event titles stay on your Mac.

## Update

Quit Next Meeting from its menu. In the cloned repository, run:

```sh
git pull --ff-only
./scripts/build.sh
open "dist/Next Meeting.app"
```
