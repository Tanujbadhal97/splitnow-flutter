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
  String get scanQrCode => hi ? 'QR कोड स्कैन करें' : 'Scan QR code';
  String get groupName => hi ? 'ग्रुप का नाम (जैसे गोवा ट्रिप)' : 'Group name (e.g. Goa Trip)';
  String get currency => hi ? 'करेंसी' : 'Currency';
  String get theme => hi ? 'थीम' : 'Theme';
  String get addFriend => hi ? 'दोस्त जोड़ें' : 'Add friend';
  String get friendName => hi ? 'दोस्त का नाम' : 'Friend name';
  String get emailOptional => hi ? 'ईमेल (वैकल्पिक)' : 'Email (optional)';
  String get createGroup => hi ? 'ग्रुप बनाएं' : 'Create group';
  String get inviteCode => hi ? 'इनवाइट कोड' : 'Invite code';
  String get enterInviteCode => hi ? 'इनवाइट कोड (जैसे SN-ABCDEF)' : 'Invite code (e.g. SN-ABCDEF)';
  String get noGroupsTitle => hi ? 'अभी कोई ग्रुप नहीं है' : 'No groups yet';
  String get noGroupsBody => hi
      ? 'नया ग्रुप बनाएं या दोस्तों का इनवाइट कोड डालकर जॉइन करें।'
      : 'Create a group or enter a friend’s invite code to get started.';

  String get totalSpend => hi ? 'कुल खर्च' : 'Total spend';
  String get pendingBalance => hi ? 'बाकी' : 'Outstanding';
  String get avgPerPerson => hi ? 'औसत / व्यक्ति' : 'Avg / person';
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
  String get categoryLabel => hi ? 'श्रेणी' : 'Category';
  String get groupLabel => hi ? 'ग्रुप' : 'Group';
  String get paidBy => hi ? 'किसने दिया' : 'Paid by';
  String get singlePayer => hi ? 'एक व्यक्ति' : 'Single payer';
  String get multiPayer => hi ? 'एक से अधिक लोग' : 'Multiple payers';
  String get splitAmong => hi ? 'किसमें बांटें' : 'Split among';
  String get splitEqual => hi ? 'बराबर' : 'Equal';
  String get splitExact => hi ? 'सटीक' : 'Exact';
  String get splitPercent => hi ? 'प्रतिशत' : 'Percent';
  String get splitShares => hi ? 'शेयर' : 'Shares';
  String get save => hi ? 'सेव करें' : 'Save';
  String get cancel => hi ? 'रद्द करें' : 'Cancel';
  String get edit => hi ? 'एडिट' : 'Edit';
  String get delete => hi ? 'हटाएं' : 'Delete';
  String get remove => hi ? 'हटाएं' : 'Remove';
  String get saved => hi ? 'सेव' : 'Saved';
  String get undo => hi ? 'वापस लें' : 'Undo';
  String get mergeNow => hi ? 'अभी मर्ज करें' : 'Merge now';
  String get mergeInto => hi ? 'मर्ज करें…' : 'Merge into…';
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
  String get exportJson => hi ? 'JSON बैकअप डाउनलोड' : 'Export JSON backup';
  String get copySummary => hi ? 'सारांश कॉपी करें' : 'Copy summary';
  String get deleteAccount => hi ? 'अकाउंट और डेटा हटाएं' : 'Delete my account & data';
  String get typeDeleteHint => hi ? 'पुष्टि करने के लिए DELETE लिखें' : 'Type DELETE to confirm';
  String get privacy => hi ? 'प्राइवेसी पॉलिसी' : 'Privacy Policy';
  String get terms => hi ? 'शर्तें' : 'Terms of Service';
  String get search => hi ? 'खर्च खोजें...' : 'Search activity...';
  String get allLabel => hi ? 'सभी' : 'All';
  String get allGroupsLabel => hi ? 'सभी ग्रुप्स' : 'All groups';
  String get noActivity => hi ? 'अभी कोई एक्टिविटी नहीं है।' : 'No activity yet.';
  String get noFriends => hi ? 'अभी कोई दोस्त नहीं जुड़ा है।' : 'No friends across groups yet.';
  String get history => hi ? 'बदलाव का इतिहास' : 'Edit history';
  String get balanced => hi ? '✓ बराबर' : '✓ Balanced';
  String get youLabel => hi ? 'आप' : 'You';

  String dupBanner(String src, String tgt) => hi
      ? 'डुप्लीकेट मिला: "$src" और "$tgt" एक ही व्यक्ति लग रहे हैं। बराबर खर्च सही करने के लिए मर्ज करें।'
      : 'Duplicate found: "$src" and "$tgt" look like the same person. Merge to auto-fix equal splits.';

  String get confirmDeleteExpenseTitle => hi ? 'खर्च हटाएं?' : 'Delete expense?';
  String confirmDeleteExpenseBody(String title) => hi
      ? 'क्या आप "$title" को हमेशा के लिए हटाना चाहते हैं?'
      : 'Permanently delete "$title" from this group?';

  String get confirmMergeTitle => hi ? 'सदस्य मर्ज करें?' : 'Merge members?';
  String confirmMergeBody(String src, String tgt) => hi
      ? '"$src" को "$tgt" में मर्ज करें? सभी बराबर खर्च अपने आप ठीक हो जाएंगे।'
      : 'Merge "$src" into "$tgt"? Equal splits containing both will be fixed automatically.';

  String get confirmRevokeTitle => hi ? 'इनवाइट रद्द करें?' : 'Revoke invite link?';
  String get confirmRevokeBody => hi
      ? 'पुराना QR और इनवाइट कोड तुरंत बंद हो जाएगा।'
      : 'The current QR code and invite code will stop working immediately.';

  String get confirmRemoveMemberTitle => hi ? 'सदस्य हटाएं?' : 'Remove member?';
  String confirmRemoveMemberBody(String name) => hi
      ? 'क्या आप "$name" को इस ग्रुप से हटाना चाहते हैं?'
      : 'Remove "$name" from this group?';

  String get msgGroupCreated => hi ? 'ग्रुप बन गया!' : 'Group created!';
  String get msgJoinedGroup => hi ? 'ग्रुप जॉइन हो गया!' : 'Joined group!';
  String get msgExpenseAdded => hi ? 'खर्च जुड़ गया!' : 'Expense added!';
  String get msgExpenseUpdated => hi ? 'खर्च अपडेट हो गया!' : 'Expense updated!';
  String get msgExpenseDeleted => hi ? 'खर्च हटाया गया।' : 'Expense deleted.';
  String get msgPhoneSaved => hi ? 'मोबाइल नंबर सेव हो गया!' : 'Phone saved and synced!';
  String get msgUpiSaved => hi ? 'UPI आईडी सेव हो गई!' : 'UPI ID saved and synced!';
  String get msgInviteCopied => hi ? 'इनवाइट कोड कॉपी हुआ' : 'Invite code copied';
  String get msgSummaryCopied => hi ? 'सारांश कॉपी हुआ' : 'Summary copied';
  String get msgCodeRotated => hi ? 'नया इनवाइट कोड बन गया!' : 'New invite code created!';
  String get msgCodeRevoked => hi ? 'इनवाइट लिंक रद्द हो गया।' : 'Invite link revoked.';
  String get msgMerged => hi ? 'मर्ज हो गया और खर्च सही कर दिए!' : 'Merged and fixed equal splits!';
  String get msgRemoved => hi ? 'सदस्य हटाया गया।' : 'Member removed.';
  String get msgFriendAdded => hi ? 'दोस्त जुड़ गया!' : 'Friend added!';
  String get msgNeedTitle => hi ? 'कृपया खर्च का नाम लिखें।' : 'Please enter a title for the expense.';
  String get msgNeedAmount => hi ? 'कृपया 0 से बड़ी रकम लिखें।' : 'Please enter an amount greater than 0.';
  String get msgNeedGroupName => hi ? 'ग्रुप का नाम लिखें (जैसे गोवा ट्रिप)।' : 'Enter a group name (e.g. Goa Trip).';
  String get msgNeedInviteCode => hi ? 'इनवाइट कोड लिखें या QR स्कैन करें।' : 'Enter an invite code or scan a QR code.';
  String get msgNeedFriendName => hi ? 'दोस्त का नाम लिखें।' : 'Enter your friend’s name.';

  String get errNeedName => hi ? 'अपना पूरा नाम लिखें।' : 'Enter your full name.';
  String get errBadPhone => hi ? 'सही 10 अंकों का मोबाइल नंबर लिखें।' : 'Enter a valid 10-digit mobile number.';
  String get errWeakPassword => hi ? 'पासवर्ड कम से कम 6 अक्षर का होना चाहिए।' : 'Password must be at least 6 characters.';
  String get errBadCreds => hi ? 'मोबाइल नंबर या पासवर्ड गलत है।' : 'Invalid mobile number or password.';
  String get errBadUpi => hi ? 'सही UPI आईडी लिखें (जैसे name@upi)।' : 'Enter a valid UPI ID (e.g. name@upi).';

  String get dupBadge => hi ? 'डुप्लीकेट' : 'Dup';
  String get shareSummary => hi ? 'सारांश शेयर करें' : 'Share summary';
  String get groupNotFound => hi ? 'ग्रुप नहीं मिला या हटा दिया गया।' : 'Group not found or deleted.';
  String get revokedBadge => hi ? 'रद्द' : 'REVOKED';
  String get expiredBadge => hi ? 'एक्सपायर' : 'EXPIRED';
  String get settlementLabel => hi ? 'सेटलमेंट' : 'Settlement';
  String get whatsapp => 'WhatsApp';
  String get addFriendOptionalHint => hi
      ? 'दोस्त जोड़ें (वैकल्पिक — आप पहले से शामिल हैं)'
      : 'Add friend (optional — you are already included)';
  String get scanOrPasteHint => hi
      ? 'दोस्त का SplitNow QR कोड स्कैन करें, या कोड / इनवाइट लिंक डालें।'
      : 'Scan a friend’s SplitNow QR code, or enter code / paste the invite link.';
  String get msgMergedSelf => hi ? 'आपके अकाउंट में मर्ज हो गया!' : 'Merged into your account!';
  String get msgUpiCopied => hi ? 'UPI लिंक कॉपी हो गया।' : 'UPI link copied to clipboard.';
  String get msgTypeDelete => hi ? 'पुष्टि करने के लिए DELETE लिखें।' : 'Type DELETE to confirm.';
  String get msgEnterValidAmount => hi ? '0 से बड़ी रकम लिखें।' : 'Enter an amount greater than 0.';

  String validTill(String date) => hi ? '$date तक मान्य' : 'Valid till $date';
  String membersCount(int n) => hi ? '$n सदस्य' : '$n ${n == 1 ? 'member' : 'members'}';
  String groupsCount(int n) => hi ? '$n ग्रुप' : '$n ${n == 1 ? 'group' : 'groups'}';
  String selectedFriends(int n) => hi ? 'चुने गए दोस्त ($n)' : 'Selected friends ($n)';
  String knownFriendsHint(int n) => hi ? 'पहले जोड़े गए दोस्त ($n)' : 'Known friends ($n)';
  String paidByText(String name) => hi ? '$name ने दिया' : 'Paid by $name';
  String payersCount(int n) => hi ? '$n लोगों ने दिया' : '$n payers';
  String paidShareLine(String paid, String share) =>
      hi ? 'दिया $paid · हिस्सा $share' : 'Paid $paid · Share $share';
  String selfWarnText(String name) => hi
      ? '"$name" आप ही लग रहे हैं — आप ग्रुप में पहले से शामिल हैं!'
      : '"$name" looks like you — you are already added to the group automatically!';
  String thisIsMeMerge(String name) =>
      hi ? 'यह मैं हूँ — $name में मर्ज करें' : 'This is me — Merge with $name';
  String mergePickerTitle(String name) =>
      hi ? '"$name" को किसमें मर्ज करें?' : 'Merge "$name" into…';
  String msgMergedInto(String src, String tgt) =>
      hi ? '"$src" को "$tgt" में मर्ज किया गया!' : 'Merged "$src" into "$tgt"!';
  String msgAddedFriend(String name) => hi ? '"$name" जुड़ गए!' : 'Added "$name"!';
  String msgNoUpi(String name) => hi
      ? '$name ने अभी UPI आईडी सेव नहीं की है (या करेंसी INR नहीं है)।'
      : '$name has not saved a UPI ID yet (or currency is not INR).';
  String confirmUndoBody(String amount, String from, String to) => hi
      ? 'क्या $from से $to का $amount सेटलमेंट वापस लेना है?'
      : 'Undo $amount from $from to $to?';
  String confirmDeleteGroupBody(String name) => hi
      ? 'इससे "$name" और इसके सभी खर्च हर सदस्य के लिए हमेशा के लिए हट जाएंगे।'
      : 'This will permanently delete "$name" and all its expenses for every member.';
  String themeLabel(String id) {
    switch (id) {
      case 'trip':
        return hi ? 'ट्रिप' : 'Trip';
      case 'home':
        return hi ? 'घर / रूम' : 'Home';
      case 'party':
        return hi ? 'पार्टी' : 'Party';
      case 'food':
        return hi ? 'खाना' : 'Food';
      case 'road':
        return hi ? 'रोड ट्रिप' : 'Road';
      default:
        return hi ? 'अन्य' : 'Other';
    }
  }

  String get scanCamera => hi ? 'कैमरा' : 'Camera';
  String get scanGallery => hi ? 'गैलरी' : 'Gallery';
  String get noQrInImage => hi ? 'इस फोटो में कोई QR कोड नहीं मिला।' : 'No QR code found in this image.';
  String get allCategoriesLabel => hi ? 'सभी श्रेणियाँ' : 'All categories';
  String get tabAllActivity => hi ? 'सभी' : 'All activity';
  String get tabSettlements => hi ? 'सेटलमेंट' : 'Settlements';
  String get filterGroup => hi ? 'ग्रुप' : 'Group';
  String get filterCategory => hi ? 'श्रेणी' : 'Category';
  String get clearFilters => hi ? 'हटाएं' : 'Clear';
  String get refresh => hi ? 'रिफ्रेश' : 'Refresh';
  String get msgNeedGroupForFriend => hi
      ? 'दोस्त जोड़ने के लिए पहले ग्रुप बनाएं या जॉइन करें।'
      : 'Create or join a group first to add a friend.';
  String activityResults(int n) => hi ? '$n रिकॉर्ड' : '$n ${n == 1 ? 'entry' : 'entries'}';
  String get overallOutstanding => hi ? 'कुल बाकी' : 'Overall, outstanding';
  String activeGroupsSummary(int active, int expenses) => hi
      ? '$active सक्रिय · $expenses कुल खर्च'
      : '$active active · $expenses total ${expenses == 1 ? 'expense' : 'expenses'}';
  String owesLine(String from, String to, String amount) =>
      hi ? '$from → $to $amount बाकी' : '$from owes $to $amount';
  String hidingSettledHint(int n) => hi
      ? '$n सेटल हो चुका ग्रुप छुपाया गया है।'
      : 'Hiding $n settled-up ${n == 1 ? 'group' : 'groups'} to keep your list clean.';
  String showSettledBtn(int n) => hi
      ? '$n सेटल ग्रुप दिखाएं'
      : 'Show $n settled-up ${n == 1 ? 'group' : 'groups'}';
  String get hideSettledBtn => hi ? 'सेटल ग्रुप छुपाएं' : 'Hide settled-up groups';
}
