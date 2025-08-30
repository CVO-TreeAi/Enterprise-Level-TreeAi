# TreeAi App Store Submission Package v1

This folder contains all the necessary assets for submitting the TreeAi app to the App Store.

## Contents

### Metadata Folder
- `app_description.txt` - Full app description for the App Store listing
- `keywords.txt` - Keywords for App Store optimization
- `privacy_policy.txt` - Information about hosting a privacy policy (URL needed for submission)

### Icons Folder
Copy the app icons from the main project here:
- App icons for various sizes should be copied from `TreeAi/Assets.xcassets/AppIcon.appiconset/`

### Screenshots Folder
Add screenshots for the following device sizes:
- iPhone (6.5" display) - 1242 x 2688 pixels
- iPhone (5.5" display) - 1242 x 2208 pixels
- iPad Pro (12.9" display) - 2732 x 2048 pixels
- iPad Pro (11" display) - 2388 x 1668 pixels

## App Store Connect Steps

1. Log in to App Store Connect (https://appstoreconnect.apple.com)
2. Go to "My Apps" and create a new app or select your existing app
3. Fill in the required information:
   - App name: TreeAi
   - Primary language: English (or your preferred language)
   - Bundle ID: Select from available IDs
   - SKU: Create a unique identifier (e.g., com.yourcompany.treeai)
   - User Access: Full Access

4. Complete the "App Information" section:
   - Privacy Policy URL: Create using one of the suggested services in the privacy_policy.txt file
   - App Category: Primary: Business, Secondary: Productivity

5. Upload the following:
   - App screenshots (from Screenshots folder)
   - App icon (1024 x 1024 pixel version)
   - Description (from app_description.txt)
   - Keywords (from keywords.txt)
   
6. Submit for Review

## Required Before Submission

- Archive the app from Xcode
- Upload the build through Xcode or Application Loader
- Complete all required metadata in App Store Connect
- Test the app thoroughly on actual devices

## Notes

- Make sure all features work as expected before submission
- Check that the app meets all App Store Review Guidelines
- Ensure the app has a working privacy policy URL 