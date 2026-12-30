# Compatibility

Every released version from 1.0.2 onward must be able to pair and exchange messages with every newer version, on either platform. A break needs Neel's approval first and is only for security.

Protocol `v` stays 1. New JSON fields are optional. Never remove, rename or retype a field, or change keys, encryption or authenticated data. Use a new frame type or feature only after the other end advertises support (today the relay advertises `"profile":true`). A feature requiring the partner's app must be advertised by that partner inside encryption.

Deploy the relay before an app that needs it, and keep accepting every released client. Never reset or move stored links. Never change the relay URL or a build identity (data folder) without migrating it.

For saved data, only add fields and ensure new code reads every old format. The WidBar widget reads the case-sensitive fields `Confirmed`, `Received` (including `Id`, `Text`, `SentAt`), `ReceivedAt`, `LastSent` (including `Id`, `Text`, `SentAt`, `Status`), `PartnerName`, `PartnerAvatar`, `PartnerAvatarOverride`, `Profile` (including `Name`, `Avatar`), and `Settings.Avatar`. Their names and JSON types are frozen. A newer widget must handle fields an older app has not written.

The connection checks pair HEAD with each release on both platforms, including cross-platform saved-data upgrades. If the relay changed since the latest release, they also pair each release with itself against the HEAD relay. Push to `ci/compat-full` to check every client pair; Windows peers in Mac-Win pairs run on macOS. Other checks cover saved data and the widget contract. They do not test installers, in-app updaters, the unmerged widget's UI, the deployed relay, or downgrades.
