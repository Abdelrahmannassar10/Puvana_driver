class ApiEndpoints {
  ApiEndpoints._();

  static const String baseUrl = 'https://puvana.onrender.com';

  static const String driverLogin = '/auth/driver/login';
  static const String adminLogin = '/auth/admin/login';
  static const String driverProfile = '/drivers/me';
  static const String savedLocations = '/drivers/me/saved-locations';
  static const String dailyRoute = '/drivers/me/daily-route';
  static const String planRoute = '/drivers/me/daily-route/plan';
  static const String startRoute = '/drivers/me/daily-route/start';
  static String stopStatus(String stopId) => '/drivers/me/daily-route/stops/$stopId';
  static const String modifyRoute = '/drivers/me/daily-route/modify';
  static const String directions = '/drivers/me/daily-route/directions';

  static const String adminDrivers = '/admin/drivers';
  static String adminDriverStatus(String driverId) => '/admin/drivers/$driverId/status';
  static String adminDriverDelete(String driverId) => '/admin/drivers/$driverId';
  static const String adminRoutes = '/admin/routes';
  static String adminRoute(String routeId) => '/admin/routes/$routeId';
  static const String adminCreateDriver = '/admin/drivers';
  static String adminDriverLocation(String driverId) => '/admin/drivers/$driverId/location';

  static const String driverOnlineStatus = '/drivers/me/online-status';
  static const String driverLocation = '/drivers/me/location';
}
