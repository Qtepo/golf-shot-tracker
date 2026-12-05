# Golf Shot Tracker — Apple Watch prototype

This is a separate watchOS prototype. It does not modify the existing PWA or its local data.

## Current prototype
- José Jurado front / center / back green coordinates for holes 1–18.
- GPS location on the Apple Watch with a 25 m accuracy threshold.
- Hole navigation.
- Club picker using the user's current bag.
- Local shot log stored on the watch.

## Build
The GitHub Actions workflow generates the Xcode project with XcodeGen and builds it for the watchOS simulator on a macOS runner.

## Important testing limitation
A simulator build does not install the app on a physical Apple Watch. Installing on the user's Watch SE requires a valid Apple signing and installation path. The free workflow validates compilation first; physical-device testing is a separate step and must be confirmed before any paid membership is purchased.

## Next steps
1. Confirm the simulator build succeeds.
2. Improve the watch interface and GPS behavior based on build feedback.
3. Design iPhone synchronization without changing the existing PWA storage schema.
4. Decide on physical-device installation only after the prototype is ready.
