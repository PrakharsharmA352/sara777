import 'package:get/get.dart';

import '../controllers/home_controller.dart';
import '../screens/add_fund_screen.dart';
import '../screens/bank_details_screen.dart';
import '../screens/contact_us_screen.dart';
import '../screens/funds_screen.dart';
import '../screens/game_bid_screen.dart';
import '../screens/game_modes_screen.dart';
import '../screens/game_rates_screen.dart';
import '../screens/history_screens.dart';
import '../screens/home_screen.dart';
import '../screens/how_to_play_screen.dart';
import '../screens/language_screen.dart';
import '../screens/login_screen.dart';
import '../screens/notification_screen.dart';
import '../screens/passbook_screen.dart';
import '../screens/password_change_screen.dart';
import '../screens/payment_qr_screen.dart';
import '../screens/phone_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/refer_screen.dart';
import '../screens/register_screen.dart';
import '../screens/select_market_screen.dart';
import '../screens/side_games_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/withdraw_screen.dart';

class Routes {
  static const splash = '/splash';
  static const language = '/language';
  static const phone = '/phone';
  static const register = '/register';
  static const login = '/login';
  static const home = '/home';
  static const notifications = '/notifications';
  static const gameModes = '/game-modes';
  static const gameBid = '/game-bid';
  static const addFund = '/add-fund';
  static const payment = '/payment';
  static const addFundHistory = '/add-fund-history';
  static const bankDetails = '/bank-details';
  static const withdraw = '/withdraw';
  static const withdrawHistory = '/withdraw-history';
  static const funds = '/funds';
  static const passbook = '/passbook';
  static const bidHistory = '/bid-history';
  static const winningHistory = '/winning-history';
  static const gameRates = '/game-rates';
  static const changePassword = '/change-password';
  static const howToPlay = '/how-to-play';
  static const selectMarket = '/select-market';
  static const profile = '/profile';
  static const contactUs = '/contact-us';
  static const refer = '/refer';

  /// Starline or Galidesawar games; the argument is the category.
  static const sideGames = '/side-games';
}

class AppPages {
  static final pages = <GetPage>[
    GetPage(name: Routes.splash, page: () => const SplashScreen()),
    GetPage(name: Routes.language, page: () => const LanguageScreen()),
    GetPage(name: Routes.phone, page: () => const PhoneScreen()),
    GetPage(name: Routes.register, page: () => const RegisterScreen()),
    GetPage(name: Routes.login, page: () => const LoginScreen()),
    GetPage(
      name: Routes.home,
      page: () => const HomeScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => HomeController())),
    ),
    GetPage(name: Routes.notifications, page: () => const NotificationScreen()),
    GetPage(name: Routes.gameModes, page: () => const GameModesScreen()),
    GetPage(name: Routes.gameBid, page: () => const GameBidScreen()),
    GetPage(name: Routes.addFund, page: () => const AddFundScreen()),
    GetPage(name: Routes.payment, page: () => const PaymentQrScreen()),
    GetPage(name: Routes.addFundHistory, page: () => const AddHistoryScreen()),
    GetPage(name: Routes.bankDetails, page: () => const BankDetailsScreen()),
    GetPage(name: Routes.funds, page: () => const FundsScreen()),
    GetPage(name: Routes.passbook, page: () => const PassBookScreen()),
    GetPage(name: Routes.withdraw, page: () => const WithdrawScreen()),
    GetPage(name: Routes.withdrawHistory, page: () => const WithdrawHistoryScreen()),
    GetPage(name: Routes.bidHistory, page: () => const BidHistoryScreen()),
    GetPage(name: Routes.winningHistory, page: () => const WinningHistoryScreen()),
    GetPage(name: Routes.gameRates, page: () => const GameRatesScreen()),
    GetPage(name: Routes.changePassword, page: () => const PasswordChangeScreen()),
    GetPage(name: Routes.howToPlay, page: () => const HowToPlayScreen()),
    GetPage(name: Routes.selectMarket, page: () => const SelectMarketScreen()),
    GetPage(name: Routes.profile, page: () => const ProfileScreen()),
    GetPage(name: Routes.contactUs, page: () => const ContactUsScreen()),
    GetPage(name: Routes.refer, page: () => const ReferScreen()),
    GetPage(name: Routes.sideGames, page: () => const SideGamesScreen()),
  ];
}
