// All wire strings live here. Feature UI only uses semantic methods.
abstract final class Topics {
  static String root(String id) => 'smarthouse/$id/';
  static String statuses(String id) => '${root(id)}status/#';
  static String events(String id) => '${root(id)}events';
  static String gateStatus(String id) => '${root(id)}status/gate';
  static String doorStatus(String id) => '${root(id)}status/door';
  static String lampStatus(String id) => '${root(id)}status/lamp';
  static String online(String id) => '${root(id)}status/online';
  static String gateCommand(String id) => '${root(id)}cmd/gate';
  static String doorCommand(String id) => '${root(id)}cmd/door';
  static String lampCommand(String id) => '${root(id)}cmd/lamp';
  static String systemCommand(String id) => '${root(id)}cmd/system';
  static const open = 'open',
      close = 'close',
      auto = 'auto',
      on = 'on',
      off = 'off';
  static const modeAuto = 'mode_auto',
      modeSecurity = 'mode_security',
      disarm = 'disarm',
      sync = 'sync';
  static const onlineValue = 'online', offlineValue = 'offline';
}
