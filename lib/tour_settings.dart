import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';

class TourPreferences extends ChangeNotifier {
  ThemeMode theme = ThemeMode.system;
  bool motion = true;
  bool nearby = true;
  bool wind = true;
  bool cameraAlerts = true;
  double duckVolume = .18;
  Future<void> _writes = Future<void>.value();
  int _changes = 0;

  Future<File> _file() async =>
      File('${(await getApplicationSupportDirectory()).path}/tour-settings.json');

  Future<void> load() async {
    final revision = _changes;
    try {
      final file = await _file();
      if (!await file.exists()) return;
      final value = jsonDecode(await file.readAsString());
      if (value is! Map || _changes != revision) return;
      theme = ThemeMode.values.firstWhere((mode) => mode.name == value['theme'],
          orElse: () => ThemeMode.system);
      motion = value['motion'] != false;
      nearby = value['nearby'] != false;
      wind = value['wind'] != false;
      cameraAlerts = value['cameraAlerts'] != false;
      final volume = value['duckVolume'];
      duckVolume = volume is num ? volume.toDouble().clamp(0, 1) : .18;
      notifyListeners();
    } catch (_) {
      // First run and corrupt files keep the current defaults.
    }
  }

  Future<void> save(void Function() update) {
    update();
    _changes++;
    notifyListeners();
    final snapshot = jsonEncode({
      'theme': theme.name,
      'motion': motion,
      'nearby': nearby,
      'wind': wind,
      'cameraAlerts': cameraAlerts,
      'duckVolume': duckVolume,
    });
    final pending = _writes.then((_) async {
      final file = await _file();
      final staging = File('${file.path}.tmp');
      await staging.writeAsString(snapshot, flush: true);
      await staging.rename(file.path);
    });
    _writes = pending.catchError((Object _) {});
    return pending;
  }
}

class TourSettingsScope extends InheritedNotifier<TourPreferences> {
  const TourSettingsScope({super.key, required TourPreferences preferences,
    required super.child}) : super(notifier: preferences);

  static TourPreferences? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TourSettingsScope>()?.notifier;
}

Duration tourMotion(BuildContext context, [int ms = 260]) =>
    MediaQuery.disableAnimationsOf(context) ||
        TourSettingsScope.maybeOf(context)?.motion == false
    ? Duration.zero : Duration(milliseconds: ms);

class TourSettingsPage extends StatefulWidget {
  const TourSettingsPage({super.key, required this.onClearTrip});
  final Future<bool> Function() onClearTrip;

  @override
  State<TourSettingsPage> createState() => _TourSettingsPageState();
}

class _TourSettingsPageState extends State<TourSettingsPage> {
  Future<void> change(VoidCallback update) async {
    try {
      await TourSettingsScope.maybeOf(context)!.save(update);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Không lưu được cài đặt trên máy.')));
      }
    }
  }

  Future<void> clearTrip() async {
    final accept = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Xóa tuyến đã lưu?'),
        content: const Text('Tuyến và dữ liệu camera của chuyến này sẽ bị xóa khỏi máy.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Giữ lại')),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Xóa tuyến')),
        ],
      ));
    if (!mounted || accept != true) return;
    String message;
    try {
      message = await widget.onClearTrip() ? 'Đã xóa tuyến' : 'Máy chưa có tuyến đã lưu';
    } catch (_) {
      message = 'Không xóa được tuyến. Thử lại sau.';
    }
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final prefs = TourSettingsScope.maybeOf(context)!;
    final colors = Theme.of(context).colorScheme;
    return ListView(
      key: const PageStorageKey('settings'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Text('Cài đặt', style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 6),
        Text('Tùy chỉnh Tour trên thiết bị này.', style: TextStyle(color: colors.onSurfaceVariant)),
        _group('Giao diện', [
          ListTile(
            leading: const Icon(Icons.palette_outlined), title: const Text('Chủ đề'),
            trailing: DropdownButton<ThemeMode>(
              value: prefs.theme, underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(value: ThemeMode.system, child: Text('Theo máy')),
                DropdownMenuItem(value: ThemeMode.light, child: Text('Sáng')),
                DropdownMenuItem(value: ThemeMode.dark, child: Text('Tối')),
              ],
              onChanged: (mode) { if (mode != null) change(() => prefs.theme = mode); },
            ),
          ),
          SwitchListTile(title: const Text('Chuyển động giao diện'), secondary: const Icon(Icons.animation),
            subtitle: const Text('Hiệu ứng chuyển tab và trạng thái phòng'),
            value: prefs.motion, onChanged: (v) => change(() => prefs.motion = v)),
        ]),
        _group('Bộ đàm và nhạc', [
          SwitchListTile(title: const Text('Ưu tiên Máy gần'), secondary: const Icon(Icons.bluetooth_searching),
            subtitle: const Text('Chế độ mặc định khi mở bộ đàm mới'),
            value: prefs.nearby, onChanged: (v) => change(() => prefs.nearby = v)),
          SwitchListTile(title: const Text('Lọc gió mạnh'), secondary: const Icon(Icons.air),
            subtitle: const Text('Mặc định cho mic tự phát khi khóa máy'),
            value: prefs.wind, onChanged: (v) => change(() => prefs.wind = v)),
          ListTile(title: const Text('Âm lượng nhạc khi có thoại'),
            leading: const Icon(Icons.graphic_eq),
            trailing: Text('${(prefs.duckVolume * 100).round()}%')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Slider(value: prefs.duckVolume, divisions: 50,
              label: '${(prefs.duckVolume * 100).round()}%',
              onChanged: (v) { setState(() => prefs.duckVolume = v); },
              onChangeEnd: (v) => change(() => prefs.duckVolume = v)),
          ),
        ]),
        _group('Dẫn đường và dữ liệu', [
          SwitchListTile(title: const Text('Hiện cảnh báo camera'), secondary: const Icon(Icons.speed_outlined),
            subtitle: const Text('Áp dụng khi dẫn đường trực tuyến và ngoại tuyến'),
            value: prefs.cameraAlerts, onChanged: (v) => change(() => prefs.cameraAlerts = v)),
          ListTile(leading: const Icon(Icons.settings_suggest_outlined),
            title: const Text('Quyền trên thiết bị'), trailing: const Icon(Icons.open_in_new, size: 18),
            subtitle: const Text('Vị trí, Bluetooth, mic và thông báo'),
            onTap: () async {
              try {
                if (await Geolocator.openAppSettings()) return;
              } catch (_) {}
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Mở phần cài đặt Tour trên thiết bị.')));
            }),
          ListTile(leading: Icon(Icons.delete_outline, color: colors.error),
            title: const Text('Xóa tuyến đã lưu'), subtitle: const Text('Gỡ tuyến ngoại tuyến khỏi máy này'),
            onTap: clearTrip),
        ]),
      ],
    );
  }

  Widget _group(String title, List<Widget> items) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(
        color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      Card(child: Column(children: items)),
    ]),
  );
}
