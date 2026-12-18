import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'zulip_localizations_ar.dart';
import 'zulip_localizations_de.dart';
import 'zulip_localizations_el.dart';
import 'zulip_localizations_en.dart';
import 'zulip_localizations_es.dart';
import 'zulip_localizations_et.dart';
import 'zulip_localizations_fr.dart';
import 'zulip_localizations_he.dart';
import 'zulip_localizations_hu.dart';
import 'zulip_localizations_hy.dart';
import 'zulip_localizations_it.dart';
import 'zulip_localizations_ja.dart';
import 'zulip_localizations_kk.dart';
import 'zulip_localizations_lv.dart';
import 'zulip_localizations_nb.dart';
import 'zulip_localizations_nn.dart';
import 'zulip_localizations_pl.dart';
import 'zulip_localizations_pt.dart';
import 'zulip_localizations_ru.dart';
import 'zulip_localizations_sk.dart';
import 'zulip_localizations_sl.dart';
import 'zulip_localizations_so.dart';
import 'zulip_localizations_sv.dart';
import 'zulip_localizations_th.dart';
import 'zulip_localizations_tr.dart';
import 'zulip_localizations_uk.dart';
import 'zulip_localizations_vi.dart';
import 'zulip_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of ZulipLocalizations
/// returned by `ZulipLocalizations.of(context)`.
///
/// Applications need to include `ZulipLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/zulip_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: ZulipLocalizations.localizationsDelegates,
///   supportedLocales: ZulipLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the ZulipLocalizations.supportedLocales
/// property.
abstract class ZulipLocalizations {
  ZulipLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static ZulipLocalizations of(BuildContext context) {
    return Localizations.of<ZulipLocalizations>(context, ZulipLocalizations)!;
  }

  static const LocalizationsDelegate<ZulipLocalizations> delegate =
      _ZulipLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ar'),
    Locale('de'),
    Locale('el'),
    Locale('en', 'GB'),
    Locale('es'),
    Locale('et'),
    Locale('fr'),
    Locale('he'),
    Locale('hu'),
    Locale('hy'),
    Locale('it'),
    Locale('ja'),
    Locale('kk'),
    Locale('lv'),
    Locale('nb'),
    Locale('nn'),
    Locale('pl'),
    Locale('pt'),
    Locale('pt', 'PT'),
    Locale('ru'),
    Locale('sk'),
    Locale('sl'),
    Locale('so'),
    Locale('sv'),
    Locale('th'),
    Locale('tr'),
    Locale('uk'),
    Locale('vi'),
    Locale('zh'),
    Locale.fromSubtags(
      languageCode: 'zh',
      countryCode: 'CN',
      scriptCode: 'Hans',
    ),
    Locale.fromSubtags(
      languageCode: 'zh',
      countryCode: 'TW',
      scriptCode: 'Hant',
    ),
  ];

  /// Title for About Zulip page.
  ///
  /// In en, this message translates to:
  /// **'About Zulip'**
  String get aboutPageTitle;

  /// Label for Zulip app version in About Zulip page
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get aboutPageAppVersion;

  /// Banner text in About Zulip page, shown in place of the app-version item when the version is unknown.
  ///
  /// In en, this message translates to:
  /// **'The app’s version information was not found.'**
  String get aboutPageAppVersionUnknown;

  /// Item title in About Zulip page to open the current version's release notes on GitHub
  ///
  /// In en, this message translates to:
  /// **'Release notes'**
  String get aboutPageReleaseNotes;

  /// Item title in About Zulip page to navigate to Licenses page
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get aboutPageOpenSourceLicenses;

  /// Title for the page to choose between Zulip accounts.
  ///
  /// In en, this message translates to:
  /// **'Choose account'**
  String get chooseAccountPageTitle;

  /// Title for the settings page.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsPageTitle;

  /// Tooltip message for main-menu button leading to the choose-account page.
  ///
  /// In en, this message translates to:
  /// **'Switch account'**
  String get switchAccountButtonTooltip;

  /// Message that appears on the loading screen after waiting for some time.
  ///
  /// In en, this message translates to:
  /// **'Your account at {url} is taking a while to load.'**
  String tryAnotherAccountMessage(Object url);

  /// Label for loading screen button prompting user to try another account.
  ///
  /// In en, this message translates to:
  /// **'Try another account'**
  String get tryAnotherAccountButton;

  /// Label for the 'Log out' button for an account on the choose-account page
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get chooseAccountPageLogOutButton;

  /// Title for a confirmation dialog for logging out.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get logOutConfirmationDialogTitle;

  /// Message for a confirmation dialog for logging out.
  ///
  /// In en, this message translates to:
  /// **'To use this account in the future, you will have to re-enter the URL for your organization and your account information.'**
  String get logOutConfirmationDialogMessage;

  /// Label for the 'Log out' button on a confirmation dialog for logging out.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logOutConfirmationDialogConfirmButton;

  /// Label for ChooseAccountPage button to add an account
  ///
  /// In en, this message translates to:
  /// **'Add an account'**
  String get chooseAccountButtonAddAnAccount;

  /// Title for a nav button that opens the 'All channels' page.
  ///
  /// In en, this message translates to:
  /// **'All channels'**
  String get navButtonAllChannels;

  /// Title for the 'All channels' page.
  ///
  /// In en, this message translates to:
  /// **'All channels'**
  String get allChannelsPageTitle;

  /// Centered text on the 'All channels' page saying that there is no content to show.
  ///
  /// In en, this message translates to:
  /// **'There are no channels you can view in this organization.'**
  String get allChannelsEmptyPlaceholderHeader;

  /// Label for button in profile screen to navigate to DMs with the shown user.
  ///
  /// In en, this message translates to:
  /// **'Send direct message'**
  String get profileButtonSendDirectMessage;

  /// Message that appears on the user profile page when the profile cannot be shown.
  ///
  /// In en, this message translates to:
  /// **'Could not show user profile.'**
  String get errorCouldNotShowUserProfile;

  /// Title for dialog asking the user to grant additional permissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions needed'**
  String get permissionsNeededTitle;

  /// Button label for permissions dialog button that opens the system settings screen.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get permissionsNeededOpenSettings;

  /// Message for dialog asking the user to grant permissions for microphone access.
  ///
  /// In en, this message translates to:
  /// **'To record a voice message, please grant Zulip additional permissions in Settings.'**
  String get permissionsDeniedMicrophoneAccess;

  /// Message for dialog asking the user to grant permissions for camera access.
  ///
  /// In en, this message translates to:
  /// **'To upload an image, please grant Zulip additional permissions in Settings.'**
  String get permissionsDeniedCameraAccess;

  /// Label in the channel action sheet for subscribing to the channel.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get actionSheetOptionSubscribe;

  /// Error title when subscribing to a channel failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to subscribe'**
  String get subscribeFailedTitle;

  /// Label for marking a channel as read.
  ///
  /// In en, this message translates to:
  /// **'Mark channel as read'**
  String get actionSheetOptionMarkChannelAsRead;

  /// Label for copy channel link button on action sheet.
  ///
  /// In en, this message translates to:
  /// **'Copy link to channel'**
  String get actionSheetOptionCopyChannelLink;

  /// Label for navigating to a channel's topic-list page.
  ///
  /// In en, this message translates to:
  /// **'List of topics'**
  String get actionSheetOptionListOfTopics;

  /// Label for navigating to a channel's channel-feed page.
  ///
  /// In en, this message translates to:
  /// **'Channel feed'**
  String get actionSheetOptionChannelFeed;

  /// Label in the channel action sheet for unsubscribing from the channel.
  ///
  /// In en, this message translates to:
  /// **'Unsubscribe'**
  String get actionSheetOptionUnsubscribe;

  /// Title for a confirmation dialog for unsubscribing from a channel.
  ///
  /// In en, this message translates to:
  /// **'Unsubscribe from {channelName}?'**
  String unsubscribeConfirmationDialogTitle(String channelName);

  /// Message for a confirmation dialog for unsubscribing from a channel when you will not have permission to resubscribe.
  ///
  /// In en, this message translates to:
  /// **'Once you leave this channel, you will not be able to rejoin.'**
  String get unsubscribeConfirmationDialogMessageCannotResubscribe;

  /// Label for the 'Unsubscribe' button on a confirmation dialog for unsubscribing from a channel.
  ///
  /// In en, this message translates to:
  /// **'Unsubscribe'**
  String get unsubscribeConfirmationDialogConfirmButton;

  /// Error title when unsubscribing from a channel failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to unsubscribe'**
  String get unsubscribeFailedTitle;

  /// Label in the channel action sheet for pinning the channel.
  ///
  /// In en, this message translates to:
  /// **'Pin to top'**
  String get actionSheetOptionPinChannel;

  /// Label in the channel action sheet for unpinning the channel.
  ///
  /// In en, this message translates to:
  /// **'Unpin from top'**
  String get actionSheetOptionUnpinChannel;

  /// Error title when pinning a channel to the top fails.
  ///
  /// In en, this message translates to:
  /// **'Failed to pin channel'**
  String get errorPinChannelFailedTitle;

  /// Error title when unpinning a channel from the top fails.
  ///
  /// In en, this message translates to:
  /// **'Failed to unpin channel'**
  String get errorUnpinChannelFailedTitle;

  /// Label for muting a topic on action sheet.
  ///
  /// In en, this message translates to:
  /// **'Mute topic'**
  String get actionSheetOptionMuteTopic;

  /// Label for unmuting a topic on action sheet.
  ///
  /// In en, this message translates to:
  /// **'Unmute topic'**
  String get actionSheetOptionUnmuteTopic;

  /// Label for following a topic on action sheet.
  ///
  /// In en, this message translates to:
  /// **'Follow topic'**
  String get actionSheetOptionFollowTopic;

  /// Label for unfollowing a topic on action sheet.
  ///
  /// In en, this message translates to:
  /// **'Unfollow topic'**
  String get actionSheetOptionUnfollowTopic;

  /// Label for the 'Mark as resolved' button on the topic action sheet.
  ///
  /// In en, this message translates to:
  /// **'Mark as resolved'**
  String get actionSheetOptionResolveTopic;

  /// Label for the 'Mark as unresolved' button on the topic action sheet.
  ///
  /// In en, this message translates to:
  /// **'Mark as unresolved'**
  String get actionSheetOptionUnresolveTopic;

  /// Error title when marking a topic as resolved failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to mark topic as resolved'**
  String get errorResolveTopicFailedTitle;

  /// Error title when marking a topic as unresolved failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to mark topic as unresolved'**
  String get errorUnresolveTopicFailedTitle;

  /// Label for the 'See who reacted' button in the message action sheet.
  ///
  /// In en, this message translates to:
  /// **'See who reacted'**
  String get actionSheetOptionSeeWhoReacted;

  /// Explanation on the 'See who reacted' sheet when the message has no reactions (because they were removed after the sheet was opened).
  ///
  /// In en, this message translates to:
  /// **'This message has no reactions.'**
  String get seeWhoReactedSheetNoReactions;

  /// In the 'See who reacted' sheet, a label for the list of emoji reactions at the top, with the total number of reactions. (An accessibility label for assistive technology.)
  ///
  /// In en, this message translates to:
  /// **'Emoji reactions ({num} total)'**
  String seeWhoReactedSheetHeaderLabel(int num);

  /// In the 'See who reacted' sheet, an emoji reaction's name and how many votes it has. (An accessibility label for assistive technology.)
  ///
  /// In en, this message translates to:
  /// **'{emojiName}: {num, plural, =1{1 vote} other{{num} votes}}'**
  String seeWhoReactedSheetEmojiNameWithVoteCount(String emojiName, int num);

  /// In the 'See who reacted' sheet, a label for the list of users who chose an emoji reaction, with the emoji's name and how many votes it has. (An accessibility label for assistive technology.)
  ///
  /// In en, this message translates to:
  /// **'Votes for {emojiName} ({num})'**
  String seeWhoReactedSheetUserListLabel(String emojiName, int num);

  /// Label for the 'View read receipts' button in the message action sheet.
  ///
  /// In en, this message translates to:
  /// **'View read receipts'**
  String get actionSheetOptionViewReadReceipts;

  /// Title for the "Read receipts" bottom sheet.
  ///
  /// In en, this message translates to:
  /// **'Read receipts'**
  String get actionSheetReadReceipts;

  /// Label in the "Read receipts" bottom sheet when one or more people have read the message.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This message has been <z-link>read</z-link> by {count} person:} other{This message has been <z-link>read</z-link> by {count} people:}}'**
  String actionSheetReadReceiptsReadCount(int count);

  /// Label in the "Read receipts" bottom sheet when no one has read the message.
  ///
  /// In en, this message translates to:
  /// **'No one has read this message yet.'**
  String get actionSheetReadReceiptsZeroReadCount;

  /// Label in the "Read receipts" bottom sheet when loading read receipts failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load read receipts.'**
  String get actionSheetReadReceiptsErrorReadCount;

  /// Label for copy message text button on action sheet.
  ///
  /// In en, this message translates to:
  /// **'Copy message text'**
  String get actionSheetOptionCopyMessageText;

  /// Label for copy message link button on action sheet.
  ///
  /// In en, this message translates to:
  /// **'Copy link to message'**
  String get actionSheetOptionCopyMessageLink;

  /// Label for mark as unread button on action sheet.
  ///
  /// In en, this message translates to:
  /// **'Mark as unread from here'**
  String get actionSheetOptionMarkAsUnread;

  /// Label for hide muted message again button on action sheet.
  ///
  /// In en, this message translates to:
  /// **'Hide muted message again'**
  String get actionSheetOptionHideMutedMessage;

  /// Label for the 'Hide link previews' button in the message action sheet.
  ///
  /// In en, this message translates to:
  /// **'Hide link previews'**
  String get actionSheetOptionHideLinkPreviews;

  /// Label for the 'Show link previews' button in the message action sheet.
  ///
  /// In en, this message translates to:
  /// **'Show link previews'**
  String get actionSheetOptionShowLinkPreviews;

  /// Label for share button on action sheet.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get actionSheetOptionShare;

  /// Label for the 'Quote message' button in the message action sheet.
  ///
  /// In en, this message translates to:
  /// **'Quote message'**
  String get actionSheetOptionQuoteMessage;

  /// Label for star button on action sheet.
  ///
  /// In en, this message translates to:
  /// **'Star message'**
  String get actionSheetOptionStarMessage;

  /// Label for unstar button on action sheet.
  ///
  /// In en, this message translates to:
  /// **'Unstar message'**
  String get actionSheetOptionUnstarMessage;

  /// Label for the 'Edit message' button in the message action sheet.
  ///
  /// In en, this message translates to:
  /// **'Edit message'**
  String get actionSheetOptionEditMessage;

  /// Label for the 'Delete message' button in the message action sheet.
  ///
  /// In en, this message translates to:
  /// **'Delete message'**
  String get actionSheetOptionDeleteMessage;

  /// Title for a confirmation dialog for deleting a message.
  ///
  /// In en, this message translates to:
  /// **'Delete message?'**
  String get deleteMessageConfirmationDialogTitle;

  /// Message for a confirmation dialog for deleting a message.
  ///
  /// In en, this message translates to:
  /// **'Deleting a message permanently removes it for everyone.'**
  String get deleteMessageConfirmationDialogMessage;

  /// Label for the 'Delete' button on a confirmation dialog for deleting a message.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteMessageConfirmationDialogConfirmButton;

  /// Error title when deleting a message failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete message'**
  String get errorDeleteMessageFailedTitle;

  /// Label for the 'Report message' button in the message action sheet.
  ///
  /// In en, this message translates to:
  /// **'Report message'**
  String get actionSheetOptionReportMessage;

  /// Title for the report message dialog.
  ///
  /// In en, this message translates to:
  /// **'Report message'**
  String get reportMessageDialogTitle;

  /// Explanatory text shown under the title in the report message dialog.
  ///
  /// In en, this message translates to:
  /// **'Your report will be sent to the private moderation requests channel for this organization.'**
  String get reportMessageDescription;

  /// Label for the 'Spam' report type in the report message dialog.
  ///
  /// In en, this message translates to:
  /// **'Spam'**
  String get messageReportTypeSpam;

  /// Label for the 'Harassment' report type in the report message dialog.
  ///
  /// In en, this message translates to:
  /// **'Harassment'**
  String get messageReportTypeHarassment;

  /// Label for the 'Inappropriate content' report type in the report message dialog.
  ///
  /// In en, this message translates to:
  /// **'Inappropriate content'**
  String get messageReportTypeInappropriate;

  /// Label for the 'Violates community norms' report type in the report message dialog.
  ///
  /// In en, this message translates to:
  /// **'Violates community norms'**
  String get messageReportTypeNorms;

  /// Label for the 'Other reason' report type in the report message dialog.
  ///
  /// In en, this message translates to:
  /// **'Other reason'**
  String get messageReportTypeOther;

  /// Label text for the report reason dropdown in the report message dialog.
  ///
  /// In en, this message translates to:
  /// **'What’s the problem with this message?'**
  String get reportMessageReasonLabel;

  /// Label text for the description field in the report message dialog.
  ///
  /// In en, this message translates to:
  /// **'Can you provide more details?'**
  String get reportMessageDescriptionLabel;

  /// Validation error shown in the report message dialog when the report type is "Other" and no description is provided.
  ///
  /// In en, this message translates to:
  /// **'Please provide details.'**
  String get reportMessageDescriptionRequired;

  /// Label for the submit button in the report message dialog.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get reportMessageSubmitButton;

  /// Snackbar message shown after successfully reporting a message.
  ///
  /// In en, this message translates to:
  /// **'Message reported'**
  String get reportMessageSuccess;

  /// Error title when reporting a message failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to report message'**
  String get errorReportMessageFailedTitle;

  /// Option to mark a specific topic as read in the action sheet.
  ///
  /// In en, this message translates to:
  /// **'Mark topic as read'**
  String get actionSheetOptionMarkTopicAsRead;

  /// Label for copy topic link button in action sheet.
  ///
  /// In en, this message translates to:
  /// **'Copy link to topic'**
  String get actionSheetOptionCopyTopicLink;

  /// The title of an action sheet for a 1:1 DM conversation with another user.
  ///
  /// In en, this message translates to:
  /// **'DMs with {user}'**
  String actionSheetTitleDm(String user);

  /// The title of an action sheet for the 1:1 DM conversation with yourself.
  ///
  /// In en, this message translates to:
  /// **'DMs with yourself'**
  String get actionSheetTitleSelfDm;

  /// The title of an action sheet for a group DM conversation.
  ///
  /// In en, this message translates to:
  /// **'Group DM'**
  String get actionSheetTitleGroupDm;

  /// Option to view the user's profile in the action sheet for a 1:1 DM conversation.
  ///
  /// In en, this message translates to:
  /// **'View profile'**
  String get actionSheetOptionViewProfile;

  /// Option to mark a DM conversation as read in the action sheet.
  ///
  /// In en, this message translates to:
  /// **'Mark conversation as read'**
  String get actionSheetOptionMarkDmConversationAsRead;

  /// Error title when third-party authentication has an operational error (not necessarily caused by invalid credentials).
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorWebAuthOperationalErrorTitle;

  /// Error message when third-party authentication has an operational error (not necessarily caused by invalid credentials).
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred.'**
  String get errorWebAuthOperationalError;

  /// Error title on attempting to log into an account that's already logged in.
  ///
  /// In en, this message translates to:
  /// **'Account already logged in'**
  String get errorAccountLoggedInTitle;

  /// Error message on attempting to log into an account that's already logged in.
  ///
  /// In en, this message translates to:
  /// **'The account {email} at {server} is already in your list of accounts.'**
  String errorAccountLoggedIn(String email, String server);

  /// Error message when the source of a message could not be fetched.
  ///
  /// In en, this message translates to:
  /// **'Could not fetch message source.'**
  String get errorCouldNotFetchMessageSource;

  /// Error title on failure in opening a file someone previously uploaded to Zulip
  ///
  /// In en, this message translates to:
  /// **'Could not access uploaded file'**
  String get errorCouldNotAccessUploadedFileTitle;

  /// Error message when copying the text of a message to the user's system clipboard failed.
  ///
  /// In en, this message translates to:
  /// **'Copying failed'**
  String get errorCopyingFailed;

  /// Error title when the specified file failed to upload.
  ///
  /// In en, this message translates to:
  /// **'Failed to upload file: {filename}'**
  String errorFailedToUploadFileTitle(String filename);

  /// The name of a file, and its size in mebibytes.
  ///
  /// In en, this message translates to:
  /// **'{filename}: {size} MiB'**
  String filenameAndSizeInMiB(String filename, String size);

  /// Error message when attached files are too large in size.
  ///
  /// In en, this message translates to:
  /// **'{num, plural, =1{File is} other{{num} files are}} larger than the server\'s limit of {maxFileUploadSizeMib} MiB and will not be uploaded:\n\n{listMessage}'**
  String errorFilesTooLarge(
    int num,
    int maxFileUploadSizeMib,
    String listMessage,
  );

  /// Error title when attached files are too large in size.
  ///
  /// In en, this message translates to:
  /// **'{num, plural, =1{File} other{Files}} too large'**
  String errorFilesTooLargeTitle(int num);

  /// Error message when the user selected files, photos, or videos to attach, but none of them could be loaded.
  ///
  /// In en, this message translates to:
  /// **'The selected files could not be loaded.'**
  String get errorCouldNotLoadSelectedFiles;

  /// Error message when an attached file could not be read.
  ///
  /// In en, this message translates to:
  /// **'Could not read file: {filename}'**
  String errorCouldNotReadFile(String filename);

  /// Error title for login when input is invalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid input'**
  String get errorLoginInvalidInputTitle;

  /// Error title for login when signing into a Zulip server fails.
  ///
  /// In en, this message translates to:
  /// **'Login failed'**
  String get errorLoginFailedTitle;

  /// Error message for compose box when a message could not be sent.
  ///
  /// In en, this message translates to:
  /// **'Message not sent'**
  String get errorMessageNotSent;

  /// Error message for compose box when a message edit could not be saved.
  ///
  /// In en, this message translates to:
  /// **'Message not saved'**
  String get errorMessageEditNotSaved;

  /// Error message when the app could not connect to the server.
  ///
  /// In en, this message translates to:
  /// **'Failed to connect to server:\n{url}'**
  String errorLoginCouldNotConnect(String url);

  /// Error title when the app could not connect to the server.
  ///
  /// In en, this message translates to:
  /// **'Could not connect'**
  String get errorCouldNotConnectTitle;

  /// Error message when loading a message that does not exist.
  ///
  /// In en, this message translates to:
  /// **'That message does not seem to exist.'**
  String get errorMessageDoesNotSeemToExist;

  /// Error message when quoting a message failed.
  ///
  /// In en, this message translates to:
  /// **'Quotation failed'**
  String get errorQuotationFailed;

  /// Error message that quotes an error from the server.
  ///
  /// In en, this message translates to:
  /// **'The server said:\n\n{message}'**
  String errorServerMessage(String message);

  /// Short error message for a generic unknown error connecting to the server.
  ///
  /// In en, this message translates to:
  /// **'Error connecting to Zulip. Retrying…'**
  String get errorConnectingToServerShort;

  /// Dialog error message for a generic unknown error connecting to the server with details.
  ///
  /// In en, this message translates to:
  /// **'Error connecting to Zulip at {serverUrl}. Will retry:\n\n{error}'**
  String errorConnectingToServerDetails(String serverUrl, String error);

  /// Error title on failing to handle a Zulip server event.
  ///
  /// In en, this message translates to:
  /// **'Error handling a Zulip event. Retrying connection…'**
  String get errorHandlingEventTitle;

  /// Error details on failing to handle a Zulip server event.
  ///
  /// In en, this message translates to:
  /// **'Error handling a Zulip event from {serverUrl}; will retry.\n\nError: {error}\n\nEvent: {event}'**
  String errorHandlingEventDetails(
    String serverUrl,
    String error,
    String event,
  );

  /// Error title when opening a link failed.
  ///
  /// In en, this message translates to:
  /// **'Unable to open link'**
  String get errorCouldNotOpenLinkTitle;

  /// Error message when opening a link failed.
  ///
  /// In en, this message translates to:
  /// **'Link could not be opened: {url}'**
  String errorCouldNotOpenLink(String url);

  /// Error message when muting a topic failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to mute topic'**
  String get errorMuteTopicFailed;

  /// Error message when unmuting a topic failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to unmute topic'**
  String get errorUnmuteTopicFailed;

  /// Error message when following a topic failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to follow topic'**
  String get errorFollowTopicFailed;

  /// Error message when unfollowing a topic failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to unfollow topic'**
  String get errorUnfollowTopicFailed;

  /// Error message when sharing a message failed.
  ///
  /// In en, this message translates to:
  /// **'Sharing failed'**
  String get errorSharingFailed;

  /// Error title when starring a message failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to star message'**
  String get errorStarMessageFailedTitle;

  /// Error title when unstarring a message failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to unstar message'**
  String get errorUnstarMessageFailedTitle;

  /// Error title when hiding the link previews on a message failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to hide link previews'**
  String get errorHideLinkPreviewsFailedTitle;

  /// Error title when showing the link previews on a message failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to show link previews'**
  String get errorShowLinkPreviewsFailedTitle;

  /// Error title when an exception prevented us from opening the compose box for editing a message.
  ///
  /// In en, this message translates to:
  /// **'Could not edit message'**
  String get errorCouldNotEditMessageTitle;

  /// Success message after the app version was copied to the user's system clipboard.
  ///
  /// In en, this message translates to:
  /// **'App version copied'**
  String get successAppVersionCopied;

  /// Success message after copy link action completed.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get successLinkCopied;

  /// Message when content of a message was copied to the user's system clipboard.
  ///
  /// In en, this message translates to:
  /// **'Message text copied'**
  String get successMessageTextCopied;

  /// Message when link of a message was copied to the user's system clipboard.
  ///
  /// In en, this message translates to:
  /// **'Message link copied'**
  String get successMessageLinkCopied;

  /// Message when link of a topic was copied to the user's system clipboard.
  ///
  /// In en, this message translates to:
  /// **'Topic link copied'**
  String get successTopicLinkCopied;

  /// Message when link of a channel was copied to the user's system clipboard.
  ///
  /// In en, this message translates to:
  /// **'Channel link copied'**
  String get successChannelLinkCopied;

  /// Label text for a banner replacing the compose box when you cannot send messages in the DM conversation because one or more members are deactivated.
  ///
  /// In en, this message translates to:
  /// **'You cannot send messages to deactivated users.'**
  String get composeBoxBannerLabelDeactivatedDmRecipient;

  /// Label text for a banner replacing the compose box when you cannot send messages in the DM conversation because one or more members are unknown.
  ///
  /// In en, this message translates to:
  /// **'You cannot send messages to unknown users.'**
  String get composeBoxBannerLabelUnknownDmRecipient;

  /// Label text for a banner replacing the compose box when you cannot send messages in the channel for an unspecified reason.
  ///
  /// In en, this message translates to:
  /// **'You cannot send messages here.'**
  String get composeBoxBannerLabelCannotSendUnspecifiedReason;

  /// Label text for a banner replacing the compose box when you do not have permission to send messages in the channel.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to post in this channel.'**
  String get composeBoxBannerLabelCannotSendInChannel;

  /// Label text for a compose-box banner when you are viewing an unsubscribed channel.
  ///
  /// In en, this message translates to:
  /// **'Replies to your messages will not appear automatically.'**
  String get composeBoxBannerLabelUnsubscribed;

  /// Label text for a compose-box banner when you are viewing an unsubscribed channel in which you do not have permission to send messages.
  ///
  /// In en, this message translates to:
  /// **'New messages will not appear automatically.'**
  String get composeBoxBannerLabelUnsubscribedWhenCannotSend;

  /// Label text for the 'Refresh' button in the compose-box banner when you are viewing an unsubscribed channel.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get composeBoxBannerButtonRefresh;

  /// Label text for the 'Subscribe' button in the compose-box banner when you are viewing an unsubscribed channel.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get composeBoxBannerButtonSubscribe;

  /// Label text for the compose-box banner when you are editing a message.
  ///
  /// In en, this message translates to:
  /// **'Edit message'**
  String get composeBoxBannerLabelEditMessage;

  /// Label text for the 'Cancel' button in the compose-box banner when you are editing a message.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get composeBoxBannerButtonCancel;

  /// Label text for the 'Save' button in the compose-box banner when you are editing a message.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get composeBoxBannerButtonSave;

  /// Error title when a message edit cannot be saved because there is another edit already in progress.
  ///
  /// In en, this message translates to:
  /// **'Cannot edit message'**
  String get editAlreadyInProgressTitle;

  /// Error message when a message edit cannot be saved because there is another edit already in progress.
  ///
  /// In en, this message translates to:
  /// **'An edit is already in progress. Please wait for it to complete.'**
  String get editAlreadyInProgressMessage;

  /// Text on a message in the message list saying that a message edit request is processing. (Use ALL CAPS for cased alphabets: Latin, Greek, Cyrillic, etc.)
  ///
  /// In en, this message translates to:
  /// **'SAVING EDIT…'**
  String get savingMessageEditLabel;

  /// Text on a message in the message list saying that a message edit request failed. (Use ALL CAPS for cased alphabets: Latin, Greek, Cyrillic, etc.)
  ///
  /// In en, this message translates to:
  /// **'EDIT NOT SAVED'**
  String get savingMessageEditFailedLabel;

  /// Title for a confirmation dialog for discarding message text that was typed into the compose box.
  ///
  /// In en, this message translates to:
  /// **'Discard the message you’re writing?'**
  String get discardDraftConfirmationDialogTitle;

  /// Message for a confirmation dialog for discarding message text that was typed into the compose box, when editing a message.
  ///
  /// In en, this message translates to:
  /// **'When you edit a message, the content that was previously in the compose box is discarded.'**
  String get discardDraftForEditConfirmationDialogMessage;

  /// Message for a confirmation dialog when restoring an outbox message, for discarding message text that was typed into the compose box.
  ///
  /// In en, this message translates to:
  /// **'When you restore an unsent message, the content that was previously in the compose box is discarded.'**
  String get discardDraftForOutboxConfirmationDialogMessage;

  /// Label for the 'Discard' button on a confirmation dialog for discarding message text that was typed into the compose box.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardDraftConfirmationDialogConfirmButton;

  /// Tooltip for compose box icon to attach a file to the message.
  ///
  /// In en, this message translates to:
  /// **'Attach files'**
  String get composeBoxAttachFilesTooltip;

  /// Tooltip for compose box icon to attach media to the message.
  ///
  /// In en, this message translates to:
  /// **'Attach images or videos'**
  String get composeBoxAttachMediaTooltip;

  /// Tooltip for compose box icon to attach an image from the camera to the message.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get composeBoxAttachFromCameraTooltip;

  /// Hint text for content input when sending a message.
  ///
  /// In en, this message translates to:
  /// **'Type a message'**
  String get composeBoxGenericContentHint;

  /// Label for the compose button in the new DM sheet that starts composing a message to the selected users.
  ///
  /// In en, this message translates to:
  /// **'Compose'**
  String get newDmSheetComposeButtonLabel;

  /// Title displayed at the top of the new DM screen.
  ///
  /// In en, this message translates to:
  /// **'New DM'**
  String get newDmSheetScreenTitle;

  /// Label for the floating action button (FAB) that opens the new DM sheet.
  ///
  /// In en, this message translates to:
  /// **'New DM'**
  String get newDmFabButtonLabel;

  /// Hint text for the search bar when no users are selected
  ///
  /// In en, this message translates to:
  /// **'Add one or more users'**
  String get newDmSheetSearchHintEmpty;

  /// Hint text for the search bar when at least one user is selected.
  ///
  /// In en, this message translates to:
  /// **'Add another user…'**
  String get newDmSheetSearchHintSomeSelected;

  /// Message shown in the new DM sheet when no users match the search.
  ///
  /// In en, this message translates to:
  /// **'No users found'**
  String get newDmSheetNoUsersFound;

  /// Hint text for content input when sending a message to one other person.
  ///
  /// In en, this message translates to:
  /// **'Message @{user}'**
  String composeBoxDmContentHint(String user);

  /// Hint text for content input when sending a message to a group.
  ///
  /// In en, this message translates to:
  /// **'Message group'**
  String get composeBoxGroupDmContentHint;

  /// Hint text for content input when sending a message to yourself.
  ///
  /// In en, this message translates to:
  /// **'Write yourself a note'**
  String get composeBoxSelfDmContentHint;

  /// Hint text for content input when sending a message to a channel.
  ///
  /// In en, this message translates to:
  /// **'Message {destination}'**
  String composeBoxChannelContentHint(String destination);

  /// Hint text for content input when the compose box is preparing to edit a message.
  ///
  /// In en, this message translates to:
  /// **'Preparing…'**
  String get preparingEditMessageContentInput;

  /// Tooltip for the compose-box button that records a voice message, shown in place of the send button when there is no message to send.
  ///
  /// In en, this message translates to:
  /// **'Hold to record a voice message'**
  String get composeBoxVoiceMessageTooltip;

  /// Message shown briefly when the user taps the voice-message button without holding it.
  ///
  /// In en, this message translates to:
  /// **'Hold the button to record a voice message. Release to send it.'**
  String get composeBoxVoiceMessageHoldHint;

  /// Hint shown while recording a voice message, saying how to discard the recording.
  ///
  /// In en, this message translates to:
  /// **'Slide to cancel'**
  String get composeBoxVoiceMessageSlideToCancel;

  /// Hint shown while recording a voice message, when releasing the button would discard the recording.
  ///
  /// In en, this message translates to:
  /// **'Release to cancel'**
  String get composeBoxVoiceMessageReleaseToCancel;

  /// Message shown in the compose box while a recorded voice message is being uploaded and sent.
  ///
  /// In en, this message translates to:
  /// **'Sending voice message…'**
  String get composeBoxVoiceMessageSending;

  /// Tooltip for send button in compose box.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get composeBoxSendTooltip;

  /// Replacement name for channel when it cannot be found in the store.
  ///
  /// In en, this message translates to:
  /// **'(unknown channel)'**
  String get unknownChannelName;

  /// Hint text for topic input widget in compose box.
  ///
  /// In en, this message translates to:
  /// **'Topic'**
  String get composeBoxTopicHintText;

  /// Hint text for topic input widget in compose box when topics are optional.
  ///
  /// In en, this message translates to:
  /// **'Enter a topic (skip for “{defaultTopicName}”)'**
  String composeBoxEnterTopicOrSkipHintText(String defaultTopicName);

  /// Placeholder in compose box showing the specified file is currently uploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading {filename}…'**
  String composeBoxUploadingFilename(String filename);

  /// Placeholder in compose box showing the quoted message is currently loading.
  ///
  /// In en, this message translates to:
  /// **'(loading message {messageId})'**
  String composeBoxLoadingMessage(int messageId);

  /// Name placeholder to use for a user when we don't know their name.
  ///
  /// In en, this message translates to:
  /// **'(unknown user)'**
  String get unknownUserName;

  /// Message list page title for a DM group that only includes yourself.
  ///
  /// In en, this message translates to:
  /// **'DMs with yourself'**
  String get dmsWithYourselfPageTitle;

  /// Message list recipient header for a DM group with others.
  ///
  /// In en, this message translates to:
  /// **'You and {others}'**
  String messageListGroupYouAndOthers(String others);

  /// Message list page title for a DM group with others.
  ///
  /// In en, this message translates to:
  /// **'DMs with {others}'**
  String dmsWithOthersPageTitle(String others);

  /// Placeholder for some message-list pages when there are no messages.
  ///
  /// In en, this message translates to:
  /// **'There are no messages here.'**
  String get emptyMessageList;

  /// Placeholder for the 'Combined feed' page when there are no messages.
  ///
  /// In en, this message translates to:
  /// **'There are no messages in your combined feed.'**
  String get emptyMessageListCombinedFeed;

  /// Placeholder for a channel or topic page when there are no messages and you don’t have content access.
  ///
  /// In en, this message translates to:
  /// **'You don’t have <z-link>content access</z-link> to this channel.'**
  String get emptyMessageListChannelWithoutContentAccess;

  /// Placeholder for a channel page when there are no messages and the channel does not exist or you don't have access to it.
  ///
  /// In en, this message translates to:
  /// **'This channel doesn’t exist, or you are not allowed to view it.'**
  String get emptyMessageListChannelUnavailable;

  /// Placeholder for the self-DM page when there are no messages.
  ///
  /// In en, this message translates to:
  /// **'You have not sent any direct messages to yourself yet!'**
  String get emptyMessageListSelfDmHeader;

  /// Extra detail in the placeholder for the self-DM page when there are no messages.
  ///
  /// In en, this message translates to:
  /// **'Use this space for personal notes, or to test out Zulip features.'**
  String get emptyMessageListSelfDmMessage;

  /// Placeholder for a 1:1 DM page when there are no messages.
  ///
  /// In en, this message translates to:
  /// **'You have no direct messages with {person} yet.'**
  String emptyMessageListDm(String person);

  /// Placeholder for a 1:1 DM page when there are no messages and the other user is deactivated.
  ///
  /// In en, this message translates to:
  /// **'You have no direct messages with {person}.'**
  String emptyMessageListDmDeactivatedUser(String person);

  /// Placeholder for a 1:1 DM page when there are no messages and the other user's name is unavailable.
  ///
  /// In en, this message translates to:
  /// **'You have no direct messages with this user.'**
  String get emptyMessageListDmUnknownUser;

  /// Placeholder for a group DM page when there are no messages.
  ///
  /// In en, this message translates to:
  /// **'You have no direct messages with these users yet.'**
  String get emptyMessageListGroupDm;

  /// Placeholder for a group DM page when there are no messages and one or more participants is deactivated.
  ///
  /// In en, this message translates to:
  /// **'You have no direct messages with these users.'**
  String get emptyMessageListGroupDmDeactivatedUser;

  /// Extra detail in the placeholder for some DM pages when there are no messages.
  ///
  /// In en, this message translates to:
  /// **'Why not start the conversation?'**
  String get emptyMessageListDmStartConversation;

  /// Placeholder for the 'Mentions' page when there are no messages.
  ///
  /// In en, this message translates to:
  /// **'This view will show messages where you are <z-link>mentioned</z-link>.'**
  String get emptyMessageListMentionsHeader;

  /// Extra detail in the placeholder for the 'Mentions' page when there are no messages.
  ///
  /// In en, this message translates to:
  /// **'To call attention to a message, you can mention a user, a group, topic participants, or all subscribers to a channel. Type @ in the compose box, and choose who you’d like to mention from the list of suggestions.'**
  String get emptyMessageListMentionsMessage;

  /// Placeholder for the 'Starred' page when there are no messages.
  ///
  /// In en, this message translates to:
  /// **'You have no starred messages.'**
  String get emptyMessageListStarredHeader;

  /// Extra detail in the placeholder for the 'Starred' page when there are no messages. The {button} placeholder will be the button's translated text.
  ///
  /// In en, this message translates to:
  /// **'<z-link>Starring</z-link> is a good way to keep track of important messages, such as tasks you need to go back to, or useful references. To star a message, long-press it and tap “{button}.”'**
  String emptyMessageListStarredMessage(String button);

  /// Placeholder for the 'Search' page when there are no messages.
  ///
  /// In en, this message translates to:
  /// **'No search results.'**
  String get emptyMessageListSearch;

  /// Message list recipient header for a DM group that only includes yourself.
  ///
  /// In en, this message translates to:
  /// **'Messages with yourself'**
  String get messageListGroupYouWithYourself;

  /// Content validation error message when the message is too long.
  ///
  /// In en, this message translates to:
  /// **'Message length shouldn\'t be greater than 10000 characters.'**
  String get contentValidationErrorTooLong;

  /// Content validation error message when the message is empty.
  ///
  /// In en, this message translates to:
  /// **'You have nothing to send!'**
  String get contentValidationErrorEmpty;

  /// Content validation error message when a quotation has not completed yet.
  ///
  /// In en, this message translates to:
  /// **'Please wait for the quotation to complete.'**
  String get contentValidationErrorQuoteAndReplyInProgress;

  /// Content validation error message when attachments have not finished uploading.
  ///
  /// In en, this message translates to:
  /// **'Please wait for the upload to complete.'**
  String get contentValidationErrorUploadInProgress;

  /// Button label in dialogs to cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get dialogCancel;

  /// Button label in dialogs to proceed.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get dialogContinue;

  /// Button label in dialogs to close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get dialogClose;

  /// Button label in error dialogs to open a web page with more information.
  ///
  /// In en, this message translates to:
  /// **'Learn more'**
  String get errorDialogLearnMore;

  /// Button label in error dialogs to acknowledge the error and close the dialog.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get errorDialogContinue;

  /// Generic title for error dialog.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get errorDialogTitle;

  /// Button label for snack bar button that opens a dialog with more details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get snackBarDetails;

  /// Tooltip in lightbox for the copy link action.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get lightboxCopyLinkTooltip;

  /// Tooltip for the play button of an audio player in a message.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get audioPlayerPlayTooltip;

  /// Tooltip for the pause button of an audio player in a message.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get audioPlayerPauseTooltip;

  /// Tooltip for the button, shown in place of the play button of an audio player in a message, that opens the audio file in the browser after it failed to play.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get audioPlayerOpenInBrowserTooltip;

  /// The current playback position of an audio player in a message.
  ///
  /// In en, this message translates to:
  /// **'Current position'**
  String get audioPlayerCurrentPosition;

  /// The total duration of the audio in an audio player in a message.
  ///
  /// In en, this message translates to:
  /// **'Audio duration'**
  String get audioPlayerDuration;

  /// The current playback position of the video playing in the lightbox.
  ///
  /// In en, this message translates to:
  /// **'Current position'**
  String get lightboxVideoCurrentPosition;

  /// The total duration of the video playing in the lightbox.
  ///
  /// In en, this message translates to:
  /// **'Video duration'**
  String get lightboxVideoDuration;

  /// Title for login page.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get loginPageTitle;

  /// Button text to submit login credentials.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get loginFormSubmitLabel;

  /// Text on the divider between the username/password form and the third-party login options. Uppercase (for languages with letter case).
  ///
  /// In en, this message translates to:
  /// **'OR'**
  String get loginMethodDivider;

  /// Semantic label for divider between the username/password form and the third-party login options.
  ///
  /// In en, this message translates to:
  /// **'Log-in alternatives'**
  String get loginMethodDividerSemanticLabel;

  /// Button to use {method} to sign in to the app.
  ///
  /// In en, this message translates to:
  /// **'Sign in with {method}'**
  String signInWithFoo(String method);

  /// Title for page to add a Zulip account.
  ///
  /// In en, this message translates to:
  /// **'Add an account'**
  String get loginAddAnAccountPageTitle;

  /// Label in login page for Zulip realm/org URL entry.
  ///
  /// In en, this message translates to:
  /// **'Your Zulip organization URL'**
  String get loginRealmUrlLabel;

  /// Helper text below the Zulip organization URL entry field on the login page.
  ///
  /// In en, this message translates to:
  /// **'This is the address you would use to open Zulip in a browser.'**
  String get loginRealmUrlHelperText;

  /// Tooltip for the 'help' icon button for the org-URL input in the login flow.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get loginRealmUrlHelpButton;

  /// Icon label for button to hide password in input form.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get loginHidePassword;

  /// Label for input when an email address is required to log in.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get loginEmailLabel;

  /// Error message when an empty email address was provided.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email.'**
  String get loginErrorMissingEmail;

  /// Label for password input field.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get loginPasswordLabel;

  /// Error message when an empty password was provided.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password.'**
  String get loginErrorMissingPassword;

  /// Label for input when a username is required to log in.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get loginUsernameLabel;

  /// Error message when an empty username was provided.
  ///
  /// In en, this message translates to:
  /// **'Please enter your username.'**
  String get loginErrorMissingUsername;

  /// Topic validation error when topic is too long.
  ///
  /// In en, this message translates to:
  /// **'Topic length shouldn\'t be greater than {maxLength, plural, =1{1 character} other{{maxLength} characters}}.'**
  String topicValidationErrorTooLong(int maxLength);

  /// Topic validation error when topic is required but was empty.
  ///
  /// In en, this message translates to:
  /// **'Topics are required in this channel.'**
  String get topicValidationErrorMandatoryButEmpty;

  /// Title for error dialog when an attempt to insert rich content failed.
  ///
  /// In en, this message translates to:
  /// **'Content not inserted'**
  String get errorContentNotInsertedTitle;

  /// Error message when the rich content to be inserted is empty or cannot be accessed.
  ///
  /// In en, this message translates to:
  /// **'The file to be inserted is empty or cannot be accessed.'**
  String get errorContentToInsertIsEmpty;

  /// Error message in the dialog for when the Zulip Server version is not allowed.
  ///
  /// In en, this message translates to:
  /// **'{url} is running Zulip Server {zulipVersion}, which is unsupported. The minimum supported version is Zulip Server {minAllowedZulipVersion}.'**
  String errorServerVersionNotAllowedMessage(
    String url,
    String zulipVersion,
    String minAllowedZulipVersion,
  );

  /// Banner message shown to server admins when the server version is no longer supported.
  ///
  /// In en, this message translates to:
  /// **'{url} is running Zulip Server {zulipVersion}, which is unsupported. Please upgrade your server as soon as possible.'**
  String serverCompatBannerAdminMessage(String url, String zulipVersion);

  /// Banner message shown to non-admin users when the server version is no longer supported.
  ///
  /// In en, this message translates to:
  /// **'{url} is running Zulip Server {zulipVersion}, which is unsupported. Please contact your server administrator about upgrading.'**
  String serverCompatBannerUserMessage(String url, String zulipVersion);

  /// Label for the button that dismisses the server compatibility warning banner.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get serverCompatBannerDismissLabel;

  /// Label for the button in the server compatibility warning banner that opens the support policy doc.
  ///
  /// In en, this message translates to:
  /// **'Learn more'**
  String get serverCompatBannerLearnMoreLabel;

  /// Error message in the dialog for invalid API key.
  ///
  /// In en, this message translates to:
  /// **'Your account at {url} could not be authenticated. Please try logging in again or use another account.'**
  String errorInvalidApiKeyMessage(String url);

  /// Error message when an API call returned an invalid response.
  ///
  /// In en, this message translates to:
  /// **'The server sent an invalid response.'**
  String get errorInvalidResponse;

  /// Error message when a network request fails.
  ///
  /// In en, this message translates to:
  /// **'Network request failed'**
  String get errorNetworkRequestFailed;

  /// Error message when an API call fails because we could not parse the response.
  ///
  /// In en, this message translates to:
  /// **'Server gave malformed response; HTTP status {httpStatus}'**
  String errorMalformedResponse(int httpStatus);

  /// Error message when an API call fails because we could not parse the response, with details of the failure.
  ///
  /// In en, this message translates to:
  /// **'Server gave malformed response; HTTP status {httpStatus}; {details}'**
  String errorMalformedResponseWithCause(int httpStatus, String details);

  /// Error message when an API call fails.
  ///
  /// In en, this message translates to:
  /// **'Network request failed: HTTP status {httpStatus}'**
  String errorRequestFailed(int httpStatus);

  /// Error message when a video fails to play.
  ///
  /// In en, this message translates to:
  /// **'Unable to play the video.'**
  String get errorVideoPlayerFailed;

  /// Body of a dialog suggesting the user open a video in the browser, after the app's video player failed to play it.
  ///
  /// In en, this message translates to:
  /// **'Try opening it in your browser instead.'**
  String get errorVideoPlayerFailedTryBrowser;

  /// Error message when an audio file fails to play.
  ///
  /// In en, this message translates to:
  /// **'Unable to play the audio.'**
  String get errorAudioPlayerFailed;

  /// Body of a dialog suggesting the user open an audio file in the browser, after the app's audio player failed to play it.
  ///
  /// In en, this message translates to:
  /// **'Try opening it in your browser instead.'**
  String get errorAudioPlayerFailedTryBrowser;

  /// Button label to confirm opening a link in the browser.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get dialogOpenInBrowser;

  /// Error message when URL is empty
  ///
  /// In en, this message translates to:
  /// **'Please enter a URL.'**
  String get serverUrlValidationErrorEmpty;

  /// Error message when URL is not in a valid format.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid URL.'**
  String get serverUrlValidationErrorInvalidUrl;

  /// Error message when URL looks like an email address
  ///
  /// In en, this message translates to:
  /// **'Please enter the server URL, not your email.'**
  String get serverUrlValidationErrorNoUseEmail;

  /// Error message when URL has an unsupported scheme.
  ///
  /// In en, this message translates to:
  /// **'The server URL must start with http:// or https://.'**
  String get serverUrlValidationErrorUnsupportedScheme;

  /// The default header text in a spoiler block ( https://zulip.com/help/spoilers ).
  ///
  /// In en, this message translates to:
  /// **'Spoiler'**
  String get spoilerDefaultHeaderText;

  /// Button text to mark messages as read.
  ///
  /// In en, this message translates to:
  /// **'Mark all messages as read'**
  String get markAllAsReadLabel;

  /// Message when marking messages as read has completed.
  ///
  /// In en, this message translates to:
  /// **'Marked {num, plural, =1{1 message} other{{num} messages}} as read.'**
  String markAsReadComplete(int num);

  /// Progress message when marking messages as read.
  ///
  /// In en, this message translates to:
  /// **'Marking messages as read…'**
  String get markAsReadInProgress;

  /// Error title when mark as read action failed.
  ///
  /// In en, this message translates to:
  /// **'Mark as read failed'**
  String get errorMarkAsReadFailedTitle;

  /// Message when marking messages as unread has completed.
  ///
  /// In en, this message translates to:
  /// **'Marked {num, plural, =1{1 message} other{{num} messages}} as unread.'**
  String markAsUnreadComplete(int num);

  /// Progress message when marking messages as unread.
  ///
  /// In en, this message translates to:
  /// **'Marking messages as unread…'**
  String get markAsUnreadInProgress;

  /// Error title when mark as unread action failed.
  ///
  /// In en, this message translates to:
  /// **'Mark as unread failed'**
  String get errorMarkAsUnreadFailedTitle;

  /// Title of the confirmation dialog for marking all messages as read. The '+' means 'this many messages or more'.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Mark {count}+ messages as read?} other{Mark {count}+ messages as read?}}'**
  String markAllAsReadConfirmationDialogTitle(int count);

  /// Title of the confirmation dialog for marking all messages as read.
  ///
  /// In en, this message translates to:
  /// **'Mark messages as read?'**
  String get markAllAsReadConfirmationDialogTitleNoCount;

  /// Message in the confirmation dialog for marking all messages as read.
  ///
  /// In en, this message translates to:
  /// **'Messages in multiple conversations may be affected.'**
  String get markAllAsReadConfirmationDialogMessage;

  /// Label for the 'Mark as read' button on a confirmation dialog for marking all messages as read.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get markAllAsReadConfirmationDialogConfirmButton;

  /// Term to use to reference the current day.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// Term to use to reference the previous day.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// Indicates a user is currently active on Zulip (not idle or offline)
  ///
  /// In en, this message translates to:
  /// **'Active now'**
  String get userActiveNow;

  /// Indicates a user is currently idle on Zulip (not active, but not offline)
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get userIdle;

  /// Indicates when a user was last active on Zulip (who is currently offline)
  ///
  /// In en, this message translates to:
  /// **'Active {minutes, plural, =1{1 minute} other{{minutes} minutes}} ago'**
  String userActiveMinutesAgo(int minutes);

  /// Indicates when a user was last active on Zulip (who is currently offline)
  ///
  /// In en, this message translates to:
  /// **'Active {hours, plural, =1{1 hour} other{{hours} hours}} ago'**
  String userActiveHoursAgo(int hours);

  /// Indicates when a user was last active on Zulip (who is currently offline)
  ///
  /// In en, this message translates to:
  /// **'Active yesterday'**
  String get userActiveYesterday;

  /// Indicates when a user was last active on Zulip (who is currently offline)
  ///
  /// In en, this message translates to:
  /// **'Active {days, plural, =1{1 day} other{{days} days}} ago'**
  String userActiveDaysAgo(int days);

  /// Indicates the date when a user was last active on Zulip (who is currently offline).
  ///
  /// The date might be day and month if recent, or day, month, and year if less recent.
  ///
  /// In en, this message translates to:
  /// **'Active {date}'**
  String userActiveDate(String date);

  /// Indicates when a user was last active on Zulip (who is currently offline)
  ///
  /// In en, this message translates to:
  /// **'Not active in the last year'**
  String get userNotActiveInYear;

  /// Label for the 'Invisible mode' switch on the profile page.
  ///
  /// In en, this message translates to:
  /// **'Invisible mode'**
  String get invisibleMode;

  /// Error title when turning on invisible mode failed.
  ///
  /// In en, this message translates to:
  /// **'Error turning on invisible mode. Please try again.'**
  String get turnOnInvisibleModeErrorTitle;

  /// Error title when turning off invisible mode failed.
  ///
  /// In en, this message translates to:
  /// **'Error turning off invisible mode. Please try again.'**
  String get turnOffInvisibleModeErrorTitle;

  /// Label for UserRole.owner
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get userRoleOwner;

  /// Label for UserRole.administrator
  ///
  /// In en, this message translates to:
  /// **'Administrator'**
  String get userRoleAdministrator;

  /// Label for UserRole.moderator
  ///
  /// In en, this message translates to:
  /// **'Moderator'**
  String get userRoleModerator;

  /// Label for UserRole.member
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get userRoleMember;

  /// Label for UserRole.guest
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get userRoleGuest;

  /// Label for UserRole.unknown
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get userRoleUnknown;

  /// The status button label in self-user profile page when status is set.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get statusButtonLabelStatusSet;

  /// The status button label in self-user profile page when status is not set.
  ///
  /// In en, this message translates to:
  /// **'Set status'**
  String get statusButtonLabelStatusUnset;

  /// The text part of the status button sub-label in self-user profile page when status text is not set.
  ///
  /// In en, this message translates to:
  /// **'No status text'**
  String get noStatusText;

  /// Title for the 'Set status' page.
  ///
  /// In en, this message translates to:
  /// **'Set status'**
  String get setStatusPageTitle;

  /// Label for the button that clears the user status, in 'Set status' page.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get statusClearButtonLabel;

  /// Label for the button that saves the user status, in 'Set status' page.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get statusSaveButtonLabel;

  /// Hint text for the status text input field in 'Set status' page.
  ///
  /// In en, this message translates to:
  /// **'Your status'**
  String get statusTextHint;

  /// A suggested user status text, 'Busy'.
  ///
  /// In en, this message translates to:
  /// **'Busy'**
  String get userStatusBusy;

  /// A suggested user status text, 'In a meeting'.
  ///
  /// In en, this message translates to:
  /// **'In a meeting'**
  String get userStatusInAMeeting;

  /// A suggested user status text, 'Commuting'.
  ///
  /// In en, this message translates to:
  /// **'Commuting'**
  String get userStatusCommuting;

  /// A suggested user status text, 'Out sick'.
  ///
  /// In en, this message translates to:
  /// **'Out sick'**
  String get userStatusOutSick;

  /// A suggested user status text, 'Vacationing'.
  ///
  /// In en, this message translates to:
  /// **'Vacationing'**
  String get userStatusVacationing;

  /// A suggested user status text, 'Working remotely'.
  ///
  /// In en, this message translates to:
  /// **'Working remotely'**
  String get userStatusWorkingRemotely;

  /// A suggested user status text, 'At the office'.
  ///
  /// In en, this message translates to:
  /// **'At the office'**
  String get userStatusAtTheOffice;

  /// Error title when updating user status failed.
  ///
  /// In en, this message translates to:
  /// **'Error updating user status. Please try again.'**
  String get updateStatusErrorTitle;

  /// Page title for the 'Search' message view.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchMessagesPageTitle;

  /// Hint text for the message search text field.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchMessagesHintText;

  /// Tooltip for the 'x' button in the search text field.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchMessagesClearButtonTooltip;

  /// Title for the page with unreads.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get inboxPageTitle;

  /// Centered text on the 'Inbox' page saying that there is no content to show.
  ///
  /// In en, this message translates to:
  /// **'There are no unread messages in your inbox.'**
  String get inboxEmptyPlaceholderHeader;

  /// Additional centered text on the 'Inbox' page saying that there is no content to show.
  ///
  /// In en, this message translates to:
  /// **'Use the buttons below to view the combined feed or list of channels.'**
  String get inboxEmptyPlaceholderMessage;

  /// Label for the channel folder for pinned channels.
  ///
  /// In en, this message translates to:
  /// **'Pinned channels'**
  String get pinnedChannelsFolderName;

  /// Label for the channel folder for other channels.
  ///
  /// In en, this message translates to:
  /// **'Other channels'**
  String get otherChannelsFolderName;

  /// Title for the page with a list of DM conversations.
  ///
  /// In en, this message translates to:
  /// **'Direct messages'**
  String get recentDmConversationsPageTitle;

  /// Short label for the recent-DMs page. Used in the bottom nav bar and for a tab in the share-to-Zulip sheet.
  ///
  /// In en, this message translates to:
  /// **'DMs'**
  String get recentDmConversationsPageShortLabel;

  /// Heading for direct messages section on the 'Inbox' message view.
  ///
  /// In en, this message translates to:
  /// **'Direct messages'**
  String get recentDmConversationsSectionHeader;

  /// Centered text on the 'Direct messages' page saying that there is no content to show.
  ///
  /// In en, this message translates to:
  /// **'You have no direct messages yet!'**
  String get recentDmConversationsEmptyPlaceholderHeader;

  /// Additional centered text on the 'Direct messages' page saying that there is no content to show.
  ///
  /// In en, this message translates to:
  /// **'Why not start a conversation?'**
  String get recentDmConversationsEmptyPlaceholderMessage;

  /// Page title for the 'Combined feed' message view.
  ///
  /// In en, this message translates to:
  /// **'Combined feed'**
  String get combinedFeedPageTitle;

  /// Page title for the 'Mentions' message view.
  ///
  /// In en, this message translates to:
  /// **'Mentions'**
  String get mentionsPageTitle;

  /// Page title for the 'Starred messages' message view.
  ///
  /// In en, this message translates to:
  /// **'Starred messages'**
  String get starredMessagesPageTitle;

  /// Title for the page with a list of subscribed channels.
  ///
  /// In en, this message translates to:
  /// **'Channels'**
  String get channelsPageTitle;

  /// Centered text on the 'Channels' page saying that there is no content to show.
  ///
  /// In en, this message translates to:
  /// **'You’re not subscribed to any channels yet.'**
  String get channelsEmptyPlaceholderHeader;

  /// Centered text on the 'Channels' page saying that there is no content to show, with a link to 'All channels'.
  ///
  /// In en, this message translates to:
  /// **'Try going to <z-link>{allChannelsPageTitle}</z-link> and joining some of them.'**
  String channelsEmptyPlaceholderMessage(String allChannelsPageTitle);

  /// Title for the modal bottom sheet about selecting an account to share content received from other apps.
  ///
  /// In en, this message translates to:
  /// **'Choose an account'**
  String get shareChooseAccountModalTitle;

  /// Label for main-menu button leading to the user's own profile.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get mainMenuMyProfile;

  /// Tooltip for button to navigate to topic-list page.
  ///
  /// In en, this message translates to:
  /// **'Topics'**
  String get topicsButtonTooltip;

  /// Tooltip for button to navigate to a given channel's feed
  ///
  /// In en, this message translates to:
  /// **'Channel feed'**
  String get channelFeedButtonTooltip;

  /// Label for a group DM conversation notification.
  ///
  /// In en, this message translates to:
  /// **'{senderFullName} to you and {numOthers, plural, =1{1 other} other{{numOthers} others}}'**
  String notifGroupDmConversationLabel(String senderFullName, int numOthers);

  /// Label for the list of pinned subscribed channels.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get pinnedSubscriptionsLabel;

  /// Label for the list of unpinned subscribed channels.
  ///
  /// In en, this message translates to:
  /// **'Unpinned'**
  String get unpinnedSubscriptionsLabel;

  /// Display name for the user themself, to show after replying in an Android notification
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get notifSelfUser;

  /// Display name for the user themself, to show on an emoji reaction added by the user.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get reactedEmojiSelfUser;

  /// Text identifying the container of reaction chips on a message. (An accessibility label for assistive technology.)
  ///
  /// In en, this message translates to:
  /// **'Reactions'**
  String get reactionChipsLabel;

  /// Text describing a reaction chip, with the emoji name and a list or number of votes. (An accessibility label for assistive technology.)
  ///
  /// In en, this message translates to:
  /// **'{emojiName}: {votes}'**
  String reactionChipLabel(String emojiName, String votes);

  /// The number of votes on a reaction chip, where the self-user and at least one other user has voted. (An accessibility label for assistive technology.)
  ///
  /// In en, this message translates to:
  /// **'{otherUsersCount, plural, =1{You and 1 other} other{You and {otherUsersCount} others}}'**
  String reactionChipVotesYouAndOthers(int otherUsersCount);

  /// Text to display when there is one user typing.
  ///
  /// In en, this message translates to:
  /// **'{typist} is typing…'**
  String onePersonTyping(String typist);

  /// Text to display when there are two users typing.
  ///
  /// In en, this message translates to:
  /// **'{typist} and {otherTypist} are typing…'**
  String twoPeopleTyping(String typist, String otherTypist);

  /// Text to display when there are multiple users typing.
  ///
  /// In en, this message translates to:
  /// **'Several people are typing…'**
  String get manyPeopleTyping;

  /// Text for "@all" wildcard-mention autocomplete option when writing a channel or DM message.
  ///
  /// In en, this message translates to:
  /// **'all'**
  String get wildcardMentionAll;

  /// Text for "@everyone" wildcard-mention autocomplete option when writing a channel or DM message.
  ///
  /// In en, this message translates to:
  /// **'everyone'**
  String get wildcardMentionEveryone;

  /// Text for "@channel" wildcard-mention autocomplete option when writing a channel message.
  ///
  /// In en, this message translates to:
  /// **'channel'**
  String get wildcardMentionChannel;

  /// Text for "@stream" wildcard-mention autocomplete option when writing a channel message in older servers.
  ///
  /// In en, this message translates to:
  /// **'stream'**
  String get wildcardMentionStream;

  /// Text for "@topic" wildcard-mention autocomplete option when writing a channel message.
  ///
  /// In en, this message translates to:
  /// **'topic'**
  String get wildcardMentionTopic;

  /// Description for "@all", "@everyone", "@channel", and "@stream" wildcard-mention autocomplete options when writing a channel message.
  ///
  /// In en, this message translates to:
  /// **'Notify channel'**
  String get wildcardMentionChannelDescription;

  /// Description for "@all", "@everyone", and "@stream" wildcard-mention autocomplete options when writing a channel message in older servers.
  ///
  /// In en, this message translates to:
  /// **'Notify stream'**
  String get wildcardMentionStreamDescription;

  /// Description for "@all" and "@everyone" wildcard-mention autocomplete options when writing a DM message.
  ///
  /// In en, this message translates to:
  /// **'Notify recipients'**
  String get wildcardMentionAllDmDescription;

  /// Description for "@topic" wildcard-mention autocomplete options when writing a channel message.
  ///
  /// In en, this message translates to:
  /// **'Notify topic'**
  String get wildcardMentionTopicDescription;

  /// Display name for the system group that includes everyone on the internet.
  ///
  /// In en, this message translates to:
  /// **'Everyone on the internet'**
  String get systemGroupNameEveryoneOnInternet;

  /// Display name for the system group that includes all users including guests.
  ///
  /// In en, this message translates to:
  /// **'Everyone including guests'**
  String get systemGroupNameEveryone;

  /// Display name for the system group that includes all users excluding guests.
  ///
  /// In en, this message translates to:
  /// **'Everyone except guests'**
  String get systemGroupNameMembers;

  /// Display name for the system group that includes all full members of the organization.
  ///
  /// In en, this message translates to:
  /// **'Full members'**
  String get systemGroupNameFullMembers;

  /// Display name for the system group that includes all users with at least the moderator role.
  ///
  /// In en, this message translates to:
  /// **'Moderators'**
  String get systemGroupNameModerators;

  /// Display name for the system group that includes all users with at least the administrator role.
  ///
  /// In en, this message translates to:
  /// **'Administrators'**
  String get systemGroupNameAdministrators;

  /// Display name for the system group that includes all users with the owner role.
  ///
  /// In en, this message translates to:
  /// **'Owners'**
  String get systemGroupNameOwners;

  /// Display name for the system group that includes nobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get systemGroupNameNobody;

  /// Label for the Feed button on the bottom navigation bar.
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get navBarFeedLabel;

  /// Label for the Menu button on the bottom navigation bar.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get navBarMenuLabel;

  /// Label for an edited message. (Use ALL CAPS for cased alphabets: Latin, Greek, Cyrillic, etc.)
  ///
  /// In en, this message translates to:
  /// **'EDITED'**
  String get messageIsEditedLabel;

  /// Label for a moved message. (Use ALL CAPS for cased alphabets: Latin, Greek, Cyrillic, etc.)
  ///
  /// In en, this message translates to:
  /// **'MOVED'**
  String get messageIsMovedLabel;

  /// Text on a message in the message list saying that a send message request failed. (Use ALL CAPS for cased alphabets: Latin, Greek, Cyrillic, etc.)
  ///
  /// In en, this message translates to:
  /// **'MESSAGE NOT SENT'**
  String get messageNotSentLabel;

  /// The list of people who voted for a poll option, wrapped in parentheses.
  ///
  /// In en, this message translates to:
  /// **'({voterNames})'**
  String pollVoterNames(String voterNames);

  /// Title for theme setting. (Use ALL CAPS for cased alphabets: Latin, Greek, Cyrillic, etc.)
  ///
  /// In en, this message translates to:
  /// **'THEME'**
  String get themeSettingTitle;

  /// Label for dark theme setting.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeSettingDark;

  /// Label for light theme setting.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeSettingLight;

  /// Label for system theme setting.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSettingSystem;

  /// Label for toggling setting to open links with in-app browser
  ///
  /// In en, this message translates to:
  /// **'Open links with in-app browser'**
  String get openLinksWithInAppBrowser;

  /// Text to display for a poll when the question is missing
  ///
  /// In en, this message translates to:
  /// **'No question.'**
  String get pollWidgetQuestionMissing;

  /// Text to display for a poll when it has no options
  ///
  /// In en, this message translates to:
  /// **'This poll has no options yet.'**
  String get pollWidgetOptionsMissing;

  /// Title of setting controlling initial anchor of message list.
  ///
  /// In en, this message translates to:
  /// **'Open message feeds at'**
  String get initialAnchorSettingTitle;

  /// Description of setting controlling initial anchor of message list.
  ///
  /// In en, this message translates to:
  /// **'You can choose whether message feeds open at your first unread message or at the newest messages.'**
  String get initialAnchorSettingDescription;

  /// Label for a value of setting controlling initial anchor of message list.
  ///
  /// In en, this message translates to:
  /// **'First unread message'**
  String get initialAnchorSettingFirstUnreadAlways;

  /// Label for a value of setting controlling initial anchor of message list.
  ///
  /// In en, this message translates to:
  /// **'First unread message in conversation views, newest message elsewhere'**
  String get initialAnchorSettingFirstUnreadConversations;

  /// Label for a value of setting controlling initial anchor of message list.
  ///
  /// In en, this message translates to:
  /// **'Newest message'**
  String get initialAnchorSettingNewestAlways;

  /// Title of setting controlling which message-list views should mark read on scroll.
  ///
  /// In en, this message translates to:
  /// **'Mark messages as read on scroll'**
  String get markReadOnScrollSettingTitle;

  /// Description of setting controlling which message-list views should mark read on scroll.
  ///
  /// In en, this message translates to:
  /// **'When scrolling through messages, should they automatically be marked as read?'**
  String get markReadOnScrollSettingDescription;

  /// Label for a value of setting controlling which message-list views should mark read on scroll.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get markReadOnScrollSettingAlways;

  /// Label for a value of setting controlling which message-list views should mark read on scroll.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get markReadOnScrollSettingNever;

  /// Label for a value of setting controlling which message-list views should mark read on scroll.
  ///
  /// In en, this message translates to:
  /// **'Only in conversation views'**
  String get markReadOnScrollSettingConversations;

  /// Description for a value of setting controlling which message-list views should mark read on scroll.
  ///
  /// In en, this message translates to:
  /// **'Messages will be automatically marked as read only when viewing a single topic or direct message conversation.'**
  String get markReadOnScrollSettingConversationsDescription;

  /// Title of settings page for experimental, in-development features
  ///
  /// In en, this message translates to:
  /// **'Experimental features'**
  String get experimentalFeatureSettingsPageTitle;

  /// Warning text on settings page for experimental, in-development features
  ///
  /// In en, this message translates to:
  /// **'These options enable features which are still under development and not ready. They may not work, and may cause issues in other areas of the app.\n\nThe purpose of these settings is for experimentation by people working on developing Zulip.'**
  String get experimentalFeatureSettingsWarning;

  /// Error title when notification opening fails
  ///
  /// In en, this message translates to:
  /// **'Failed to open notification'**
  String get errorNotificationOpenTitle;

  /// Error message when the account associated with the notification could not be found
  ///
  /// In en, this message translates to:
  /// **'The account associated with this notification could not be found.'**
  String get errorNotificationOpenAccountNotFound;

  /// Error title when adding a message reaction fails
  ///
  /// In en, this message translates to:
  /// **'Adding reaction failed'**
  String get errorReactionAddingFailedTitle;

  /// Error title when removing a message reaction fails
  ///
  /// In en, this message translates to:
  /// **'Removing reaction failed'**
  String get errorReactionRemovingFailedTitle;

  /// Error title when sharing content received from other apps fails
  ///
  /// In en, this message translates to:
  /// **'Failed to share content'**
  String get errorSharingTitle;

  /// Error title when sharing content received from other apps fails, when there is no account logged in
  ///
  /// In en, this message translates to:
  /// **'There is no account logged in. Please log in to an account and try again.'**
  String get errorSharingAccountNotLoggedIn;

  /// Label for a button opening the emoji picker.
  ///
  /// In en, this message translates to:
  /// **'more'**
  String get emojiReactionsMore;

  /// Hint text for the emoji picker search text field.
  ///
  /// In en, this message translates to:
  /// **'Search emoji'**
  String get emojiPickerSearchEmoji;

  /// Text to show at the start of a message list if there are no earlier messages.
  ///
  /// In en, this message translates to:
  /// **'No earlier messages'**
  String get noEarlierMessages;

  /// Label for the button revealing hidden message from a muted sender in message list.
  ///
  /// In en, this message translates to:
  /// **'Reveal message'**
  String get revealButtonLabel;

  /// Text to display in place of a muted user's name.
  ///
  /// In en, this message translates to:
  /// **'Muted user'**
  String get mutedUser;

  /// Tooltip for button to scroll to bottom.
  ///
  /// In en, this message translates to:
  /// **'Scroll to bottom'**
  String get scrollToBottomTooltip;

  /// The name of Zulip. This should be either 'Zulip' or a transliteration.
  ///
  /// In en, this message translates to:
  /// **'Zulip'**
  String get zulipAppTitle;

  /// Header text shown when a channel has no topics.
  ///
  /// In en, this message translates to:
  /// **'There are no topics here yet.'**
  String get topicListEmptyPlaceholderHeader;
}

class _ZulipLocalizationsDelegate
    extends LocalizationsDelegate<ZulipLocalizations> {
  const _ZulipLocalizationsDelegate();

  @override
  Future<ZulipLocalizations> load(Locale locale) {
    return SynchronousFuture<ZulipLocalizations>(
      lookupZulipLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ar',
    'de',
    'el',
    'en',
    'es',
    'et',
    'fr',
    'he',
    'hu',
    'hy',
    'it',
    'ja',
    'kk',
    'lv',
    'nb',
    'nn',
    'pl',
    'pt',
    'ru',
    'sk',
    'sl',
    'so',
    'sv',
    'th',
    'tr',
    'uk',
    'vi',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_ZulipLocalizationsDelegate old) => false;
}

ZulipLocalizations lookupZulipLocalizations(Locale locale) {
  // Lookup logic when language+script+country codes are specified.
  switch (locale.toString()) {
    case 'zh_Hans_CN':
      return ZulipLocalizationsZhHansCn();
    case 'zh_Hant_TW':
      return ZulipLocalizationsZhHantTw();
  }

  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'en':
      {
        switch (locale.countryCode) {
          case 'GB':
            return ZulipLocalizationsEnGb();
        }
        break;
      }
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'PT':
            return ZulipLocalizationsPtPt();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return ZulipLocalizationsAr();
    case 'de':
      return ZulipLocalizationsDe();
    case 'el':
      return ZulipLocalizationsEl();
    case 'en':
      return ZulipLocalizationsEn();
    case 'es':
      return ZulipLocalizationsEs();
    case 'et':
      return ZulipLocalizationsEt();
    case 'fr':
      return ZulipLocalizationsFr();
    case 'he':
      return ZulipLocalizationsHe();
    case 'hu':
      return ZulipLocalizationsHu();
    case 'hy':
      return ZulipLocalizationsHy();
    case 'it':
      return ZulipLocalizationsIt();
    case 'ja':
      return ZulipLocalizationsJa();
    case 'kk':
      return ZulipLocalizationsKk();
    case 'lv':
      return ZulipLocalizationsLv();
    case 'nb':
      return ZulipLocalizationsNb();
    case 'nn':
      return ZulipLocalizationsNn();
    case 'pl':
      return ZulipLocalizationsPl();
    case 'pt':
      return ZulipLocalizationsPt();
    case 'ru':
      return ZulipLocalizationsRu();
    case 'sk':
      return ZulipLocalizationsSk();
    case 'sl':
      return ZulipLocalizationsSl();
    case 'so':
      return ZulipLocalizationsSo();
    case 'sv':
      return ZulipLocalizationsSv();
    case 'th':
      return ZulipLocalizationsTh();
    case 'tr':
      return ZulipLocalizationsTr();
    case 'uk':
      return ZulipLocalizationsUk();
    case 'vi':
      return ZulipLocalizationsVi();
    case 'zh':
      return ZulipLocalizationsZh();
  }

  throw FlutterError(
    'ZulipLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
