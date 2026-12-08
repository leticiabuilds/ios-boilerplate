# Photos

## What it is

Pick from the library or take a photo. Images are resized to 512 px, which also drops location metadata,
and stored in the private `avatars` bucket.

## Set up

Nothing beyond the [backend](backend.md).

## Change

`App/Sources/Features/Profile/AvatarSection.swift`. For another kind of photo, create a bucket and
policy in a new migration and make sure `delete-account` removes its files.

## Remove

Delete `AvatarSection` from `ProfileView` and the camera usage text in `project.yml`.

## Test

On a device, set a photo, reopen the app offline, then delete the account and check the bucket.
