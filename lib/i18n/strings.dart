class S {
  final String lang;
  const S(this.lang);

  bool get hi => lang == 'hi';

  String get appName => 'SplitNow';
  String get tagline => hi
      ? 'दोस्तों के साथ ट्रिप व ग्रुप खर्च बांटें, फ़ोन या QR से जोड़ें और तुरंत हिसाब बराबर करें।'
      : 'Split trip & group expenses with friends, invite via phone or QR code, and settle up in real time.';

  String get navGroups => hi ? 'ग्रुप्स' : 'Groups';
  String get navFriends => hi ? 'दोस्त' : 'Friends';
  String get navActivity => hi ? 'एक्टिविटी' : 'Activity';
  String get navAccount => hi ? 'अकाउंट' : 'Account';

  String get tabSignIn => hi ? 'लॉग इन' : 'Sign in';
  String get tabCreateAccount => hi ? 'नया अकाउंट' : 'Create account';
  String get fullName => hi ? 'पूरा नाम' : 'Full name';
  String get mobileNumber => hi ? '10 अंकों का मोबाइल नंबर' : '10-digit mobile number';
  String get password => hi ? 'पासवर्ड' : 'Password';
  String get passwordMin => hi ? 'पासवर्ड (कम से कम 6 अक्षर)' : 'Password (min 6 characters)';
  String get signInBtn => hi ? 'लॉग इन करें' : 'Sign in';
  String get createAccountBtn => hi ? 'अकाउंट बनाएं' : 'Create account';
  String get recoveryHint => hi
      ? 'अपना पासवर्ड याद रखें — यह वेब ऐप और मोबाइल ऐप दोनों पर चलता है।'
      : 'Remember your password — your account syncs across SplitNow web and mobile.';

  String get newGroup => hi ? 'नया ग्रुप' : 'New group';
  String get joinGroup => hi ? 'ग्रुप जॉइन करें' : 'Join group';
  String get groupName => hi ? 'ग्रुप का नाम (जैसे गोवा ट्रिप)' : 'Group name (e.g. Goa Trip)';
  String get currency => hi ? 'करेंसी' : 'Currency';
  String get theme => hi ? 'थीम' : 'Theme';
  String get addFriend => hi ? 'दोस्त जोड़ें' : 'Add friend';
  String get friendName => hi ? 'दोस्त का नाम' : 'Friend name';
  String get createGroup => hi ? 'ग्रुप बनाएं' : 'Create group';
  String get inviteCode => hi ? 'इनवाइट कोड' : 'Invite code';
  String get enterInviteCode => hi ? 'इनवाइट कोड (जैसे SN-ABCDEF)' : 'Invite code (e.g. SN-ABCDEF)';
  String get noGroupsTitle => hi ? 'अभी कोई ग्रुप नहीं है' : 'No groups yet';
  String get noGroupsBody => hi
      ? 'नया ग्रुप बनाएं या दोस्तों का इनवाइट कोड डालकर जॉइन करें।'
      : 'Create a group or enter a friend’s invite code to get started.';

  String get totalSpend => hi ? 'कुल खर्च' : 'Total spend';
  String get pendingBalance => hi ? 'बाकी बैलेंस' : 'Total outstanding';
  String get settledUp => hi ? 'सब हिसाब बराबर!' : 'All settled up!';
  String get whoOwesWhom => hi ? 'किसे किसे पैसे देने हैं' : 'Who owes whom';
  String get memberBalances => hi ? 'सदस्यों का बैलेंस' : 'Member balances';
  String get settle => hi ? 'सेटल करें' : 'Settle';
  String get payUpi => hi ? 'UPI पे' : 'UPI Pay';
  String get remind => hi ? 'रिमाइंड' : 'Remind';
  String get addExpense => hi ? 'खर्च जोड़ें' : 'Add expense';
  String get editExpense => hi ? 'खर्च एडिट करें' : 'Edit expense';
  String get title => hi ? 'खर्च का नाम' : 'Title';
  String get amount => hi ? 'रकम' : 'Amount';
  String get date => hi ? 'तारीख' : 'Date';
  String get note => hi ? 'नोट (वैकल्पिक)' : 'Note (optional)';
  String get paidBy => hi ? 'किसने दिया' : 'Paid by';
  String get splitAmong => hi ? 'किसमें बांटें' : 'Split among';
  String get splitEqual => hi ? 'बराबर' : 'Equal';
  String get splitExact => hi ? 'सटीक' : 'Exact';
  String get splitPercent => hi ? 'प्रतिशत' : 'Percent';
  String get splitShares => hi ? 'शेयर' : 'Shares';
  String get save => hi ? 'सेव करें' : 'Save';
  String get cancel => hi ? 'रद्द करें' : 'Cancel';
  String get edit => hi ? 'एडिट' : 'Edit';
  String get delete => hi ? 'हटाएं' : 'Delete';
  String get saved => hi ? 'सेव' : 'Saved';
  String get undo => hi ? 'वापस लें' : 'Undo';
  String get mergeNow => hi ? 'अभी मर्ज करें' : 'Merge now';
  String get rotateInvite => hi ? 'नया कोड' : 'Rotate';
  String get revokeInvite => hi ? 'रद्द करें' : 'Revoke';
  String get shareInvite => hi ? 'शेयर' : 'Share';
  String get copy => hi ? 'कॉपी' : 'Copy';
  String get deleteGroup => hi ? 'ग्रुप हटाएं' : 'Delete group';
  String get logOut => hi ? 'लॉग आउट' : 'Log out';
  String get language => hi ? 'भाषा' : 'Language';
  String get phoneLabel => hi ? 'मोबाइल नंबर' : 'Phone number';
  String get upiLabel => hi ? 'UPI आईडी' : 'UPI ID';
  String get exportCsv => hi ? 'CSV एक्सपोर्ट' : 'Export CSV';
  String get copySummary => hi ? 'सारांश कॉपी करें' : 'Copy summary';
  String get deleteAccount => hi ? 'अकाउंट और डेटा हटाएं' : 'Delete my account & data';
  String get privacy => hi ? 'प्राइवेसी पॉलिसी' : 'Privacy Policy';
  String get terms => hi ? 'शर्तें' : 'Terms of Service';
  String get search => hi ? 'खर्च खोजें...' : 'Search activity...';
  String get noActivity => hi ? 'अभी कोई एक्टिविटी नहीं है।' : 'No activity yet.';
  String get noFriends => hi ? 'अभी कोई दोस्त नहीं जुड़ा है।' : 'No friends across groups yet.';
  String get history => hi ? 'बदलाव का इतिहास' : 'Edit history';

  String dupBanner(String src, String tgt) => hi
      ? 'डुप्लीकेट मिला: "$src" और "$tgt" एक ही व्यक्ति लग रहे हैं। बराबर खर्च सही करने के लिए मर्ज करें।'
      : 'Duplicate found: "$src" and "$tgt" look like the same person. Merge to auto-fix equal splits.';

  String get errNeedName => hi ? 'अपना पूरा नाम लिखें।' : 'Enter your full name.';
  String get errBadPhone => hi ? 'सही 10 अंकों का मोबाइल नंबर लिखें।' : 'Enter a valid 10-digit mobile number.';
  String get errWeakPassword => hi ? 'पासवर्ड कम से कम 6 अक्षर का होना चाहिए।' : 'Password must be at least 6 characters.';
  String get errBadCreds => hi ? 'मोबाइल नंबर या पासवर्ड गलत है।' : 'Invalid mobile number or password.';
  String get errBadUpi => hi ? 'सही UPI आईडी लिखें (जैसे name@upi)।' : 'Enter a valid UPI ID (e.g. name@upi).';
}
