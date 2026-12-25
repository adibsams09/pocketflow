part of 'app_strings.dart';

/// Welcome, log in and register screens.
mixin _AuthStrings on _StringsBase {
  // ---- Welcome ----
  // Simple welcome (25/12/2026): big logo, one short line, three short points.
  String get welcomeTagline => _t('Your semester money, sorted.', 'Duit semester, lebih teratur.');
  String get welcomePointPlan => _t('Semester plan', 'Pelan semester');
  String get welcomePointDaily => _t('Daily limit', 'Had harian');
  String get welcomePointTips => _t('Money tips', 'Tip kewangan');
  String get createStudentAccount => _t('Create student account', 'Daftar akaun pelajar');
  String get alreadyHaveAccountButton => _t('I already have an account', 'Saya sudah ada akaun');

  // ---- Log in ----
  String get welcomeBack => _t('Welcome back', 'Selamat kembali');
  String get loginSubtitle =>
      _t('Log in to continue managing your student budget.', 'Log masuk untuk terus mengurus bajet pelajar anda.');
  String get email => _t('Email', 'E-mel');
  String get emailHint => _t('name@student.edu.my', 'nama@student.edu.my');
  String get password => _t('Password', 'Kata laluan');
  String get passwordHint => _t('Your password', 'Kata laluan anda');
  String get forgotPassword => _t('Forgot password?', 'Lupa kata laluan?');
  String get logIn => _t('Log in', 'Log masuk');
  String get noAccountYet => _t("Don't have an account? ", 'Belum ada akaun? ');
  String get signUp => _t('Sign up', 'Daftar');

  // ---- Register ----
  String get verifyEmailTitle => _t('Verify your email', 'Sahkan e-mel anda');
  String verifyEmailMessage(String email) => _t(
        'We sent a confirmation link to $email. Open it to activate your account, then log in.',
        'Kami telah menghantar pautan pengesahan ke $email. Buka pautan itu untuk mengaktifkan akaun, kemudian log masuk.',
      );
  String get goToLogin => _t('Go to login', 'Pergi ke log masuk');
  String get accountDetails => _t('Account details', 'Maklumat akaun');
  String get fullName => _t('Full name', 'Nama penuh');
  String get fullNameHint => _t('e.g. Nur Aisyah binti Ahmad', 'cth. Nur Aisyah binti Ahmad');
  String get newPasswordHint =>
      _t('At least 8 characters, letters and numbers', 'Sekurang-kurangnya 8 aksara, huruf dan nombor');
  String get confirmPassword => _t('Confirm password', 'Sahkan kata laluan');
  String get confirmPasswordHint => _t('Type your password again', 'Taip kata laluan sekali lagi');
  String get academicProfile => _t('Academic profile', 'Profil akademik');
  String get academicProfileHint =>
      _t('Used to plan your budget around your semester.', 'Digunakan untuk merancang bajet mengikut semester anda.');
  String get programme => _t('Programme of study', 'Program pengajian');
  String get programmeHint => _t('e.g. Bachelor of Education (IT)', 'cth. Ijazah Sarjana Muda Pendidikan (TM)');
  String get yearOfStudy => _t('Year of study', 'Tahun pengajian');
  String get currentSemester => _t('Current semester', 'Semester semasa');
  String get mainFinancialSource => _t('Main financial source', 'Sumber kewangan utama');
  String get mainFinancialSourceHint =>
      _t('Where does most of your money come from?', 'Dari mana kebanyakan wang anda datang?');
  String get chooseFinancialSource =>
      _t('Please choose your main financial source.', 'Sila pilih sumber kewangan utama anda.');
  String get privacyPromise => _t(
        'We never ask for your IC number, matric number or bank details. '
            'Your financial records are visible only to you.',
        'Kami tidak pernah meminta nombor IC, nombor matrik atau butiran bank anda. '
            'Rekod kewangan anda hanya boleh dilihat oleh anda.',
      );
  String get createAccount => _t('Create account', 'Daftar akaun');
  String get alreadyHaveAccount => _t('Already have an account? ', 'Sudah ada akaun? ');
}
