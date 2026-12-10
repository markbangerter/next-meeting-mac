# Next Meeting for Mac

Calendar in the menu bar. Click for calendar selection and settings.

## Requirements

- macOS 14 or later and Xcode for building from source.
- The calendars you want must appear in the Mac Calendar app. To add a Google Workspace calendar, add your Google account in System Settings → Internet Accounts and enable Calendars.

## Build and run

Run `./scripts/build.sh`, then open `dist/Next Meeting.app`. The script tests the selection rules and builds a universal binary for Apple silicon and Intel. Allow Calendar access when prompted. Apple calls the read permission **Full Access**; this utility only reads.

## How it behaves

- Shows the earliest future timed, non-declined, non-canceled event from selected calendars over the next two weeks. Updates after Calendar changes, wake, and at least every 30 seconds while awake. Click or right-click → Choose Calendars to check several calendars, use Select All or Deselect All, and apply the changes together. Choose Hide meeting title for screen sharing.
- No backend, API key, accessibility privileges, or telemetry. Event titles stay on-device. Only settings are stored in local preferences.

## Share

The GitHub repo is enough to share the source. The default build is ad hoc signed for local testing only. For a downloadable release that opens normally on another Mac, build using an Apple Developer ID Application identity and a separately configured Keychain notary profile:

```sh
SIGN_IDENTITY='Developer ID Application: Your Name (TEAMID)' NOTARY_PROFILE='your-notary-profile' ./scripts/build.sh
```

This signs, notarizes, staples, verifies, and produces `dist/Next-Meeting-macOS.zip`. Upload that ZIP only after testing Calendar permissions and the click action on a clean Mac. Do not commit Apple credentials or personal calendar/meeting data. See [Apple’s macOS distribution guide](https://developer.apple.com/macos/distribution/).
