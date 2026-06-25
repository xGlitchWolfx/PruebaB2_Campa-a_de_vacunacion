import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';

void main() {
  runApp(const VaccinationApp());
}

enum Role { campaignCoordinator, brigadeCoordinator, vaccinator }

extension RoleLabel on Role {
  String get label => switch (this) {
    Role.campaignCoordinator => 'Coordinador de campaña',
    Role.brigadeCoordinator => 'Coordinador de brigada',
    Role.vaccinator => 'Vacunador',
  };

  String get key => name;
}

Role roleFromKey(String value) => Role.values.firstWhere(
  (role) => role.key == value,
  orElse: () => Role.vaccinator,
);

class AppUser {
  AppUser({
    required this.id,
    required this.cedula,
    required this.names,
    required this.lastNames,
    required this.phone,
    required this.email,
    required this.role,
    required this.password,
    required this.mustChangePassword,
    required this.sectorIds,
  });

  final String id;
  final String cedula;
  final String names;
  final String lastNames;
  final String phone;
  final String email;
  final Role role;
  String password;
  bool mustChangePassword;
  final List<String> sectorIds;

  String get fullName => '$names $lastNames';

  Map<String, dynamic> toJson() => {
    'id': id,
    'cedula': cedula,
    'names': names,
    'lastNames': lastNames,
    'phone': phone,
    'email': email,
    'role': role.key,
    'password': password,
    'mustChangePassword': mustChangePassword,
    'sectorIds': sectorIds,
  };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'],
    cedula: json['cedula'],
    names: json['names'],
    lastNames: json['lastNames'],
    phone: json['phone'],
    email: json['email'],
    role: roleFromKey(json['role']),
    password: json['password'],
    mustChangePassword: json['mustChangePassword'] ?? true,
    sectorIds: List<String>.from(json['sectorIds'] ?? const []),
  );
}

class Sector {
  const Sector({required this.id, required this.name, required this.zone});

  final String id;
  final String name;
  final String zone;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'zone': zone};

  factory Sector.fromJson(Map<String, dynamic> json) =>
      Sector(id: json['id'], name: json['name'], zone: json['zone']);
}

class VaccinationRecord {
  VaccinationRecord({
    required this.id,
    required this.ownerName,
    required this.ownerCedula,
    required this.ownerPhone,
    required this.petType,
    required this.petName,
    required this.petAge,
    required this.petSex,
    required this.vaccine,
    required this.notes,
    required this.photoPath,
    required this.latitude,
    required this.longitude,
    required this.dateTime,
    required this.sectorId,
    required this.vaccinatorId,
    required this.synced,
  });

  final String id;
  final String ownerName;
  final String ownerCedula;
  final String ownerPhone;
  final String petType;
  final String petName;
  final String petAge;
  final String petSex;
  final String vaccine;
  final String notes;
  final String photoPath;
  final double latitude;
  final double longitude;
  final DateTime dateTime;
  final String sectorId;
  final String vaccinatorId;
  bool synced;

  VaccinationRecord copyWith({
    String? ownerName,
    String? ownerCedula,
    String? ownerPhone,
    String? petType,
    String? petName,
    String? petAge,
    String? petSex,
    String? vaccine,
    String? notes,
    String? photoPath,
    double? latitude,
    double? longitude,
    String? sectorId,
    bool? synced,
  }) {
    return VaccinationRecord(
      id: id,
      ownerName: ownerName ?? this.ownerName,
      ownerCedula: ownerCedula ?? this.ownerCedula,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      petType: petType ?? this.petType,
      petName: petName ?? this.petName,
      petAge: petAge ?? this.petAge,
      petSex: petSex ?? this.petSex,
      vaccine: vaccine ?? this.vaccine,
      notes: notes ?? this.notes,
      photoPath: photoPath ?? this.photoPath,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      dateTime: DateTime.now(),
      sectorId: sectorId ?? this.sectorId,
      vaccinatorId: vaccinatorId,
      synced: synced ?? this.synced,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'ownerName': ownerName,
    'ownerCedula': ownerCedula,
    'ownerPhone': ownerPhone,
    'petType': petType,
    'petName': petName,
    'petAge': petAge,
    'petSex': petSex,
    'vaccine': vaccine,
    'notes': notes,
    'photoPath': photoPath,
    'latitude': latitude,
    'longitude': longitude,
    'dateTime': dateTime.toIso8601String(),
    'sectorId': sectorId,
    'vaccinatorId': vaccinatorId,
    'synced': synced,
  };

  factory VaccinationRecord.fromJson(Map<String, dynamic> json) =>
      VaccinationRecord(
        id: json['id'],
        ownerName: json['ownerName'],
        ownerCedula: json['ownerCedula'],
        ownerPhone: json['ownerPhone'],
        petType: json['petType'],
        petName: json['petName'],
        petAge: json['petAge'],
        petSex: json['petSex'],
        vaccine: json['vaccine'],
        notes: json['notes'] ?? '',
        photoPath: json['photoPath'] ?? '',
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        dateTime: DateTime.parse(json['dateTime']),
        sectorId: json['sectorId'],
        vaccinatorId: json['vaccinatorId'],
        synced: json['synced'] ?? false,
      );
}

class LocalRepository extends ChangeNotifier {
  static const initialPassword = 'Ecuador2026.';

  LocalRepository();

  final File _store = File(
    '${Directory.systemTemp.path}/vacunacion_canina_felina.json',
  );
  final List<AppUser> users = [];
  final List<Sector> sectors = [];
  final List<VaccinationRecord> records = [];
  AppUser? currentUser;

  Future<void> load() async {
    if (!await _store.exists()) {
      _seedData();
      await save();
      return;
    }
    final Map<String, dynamic> data;
    try {
      data = jsonDecode(await _store.readAsString()) as Map<String, dynamic>;
    } on FormatException {
      _seedData();
      await save();
      return;
    }

    users
      ..clear()
      ..addAll(
        (data['users'] as List).map(
          (item) => AppUser.fromJson(Map<String, dynamic>.from(item)),
        ),
      );
    sectors
      ..clear()
      ..addAll(
        (data['sectors'] as List).map(
          (item) => Sector.fromJson(Map<String, dynamic>.from(item)),
        ),
      );
    records
      ..clear()
      ..addAll(
        ((data['records'] ?? []) as List).map(
          (item) => VaccinationRecord.fromJson(Map<String, dynamic>.from(item)),
        ),
      );
  }

  Future<void> save() async {
    await _store.writeAsString(
      jsonEncode({'users': users, 'sectors': sectors, 'records': records}),
    );
    notifyListeners();
  }

  AppUser? login(String email, String password) {
    final user = users.where((u) => u.email == email.trim()).firstOrNull;
    if (user == null || user.password != password) return null;
    currentUser = user;
    notifyListeners();
    return user;
  }

  Future<void> changePassword(String password) async {
    currentUser!
      ..password = password
      ..mustChangePassword = false;
    await save();
  }

  Future<void> addSector(String name, String zone) async {
    sectors.add(
      Sector(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: name.trim(),
        zone: zone.trim(),
      ),
    );
    await save();
  }

  Future<void> addUser({
    required String cedula,
    required String names,
    required String lastNames,
    required String phone,
    required String email,
    required Role role,
    required List<String> sectorIds,
  }) async {
    users.add(
      AppUser(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        cedula: cedula.trim(),
        names: names.trim(),
        lastNames: lastNames.trim(),
        phone: phone.trim(),
        email: email.trim(),
        role: role,
        password: initialPassword,
        mustChangePassword: true,
        sectorIds: sectorIds,
      ),
    );
    await save();
  }

  Future<void> saveRecord(VaccinationRecord record) async {
    final index = records.indexWhere((item) => item.id == record.id);
    if (index >= 0) {
      records[index] = record;
    } else {
      records.add(record);
    }
    await save();
  }

  Future<void> syncPending() async {
    for (final record in records.where((item) => !item.synced)) {
      record.synced = true;
    }
    await save();
  }

  List<Sector> sectorsFor(AppUser user) {
    if (user.role == Role.campaignCoordinator) return sectors;
    return sectors
        .where((sector) => user.sectorIds.contains(sector.id))
        .toList();
  }

  List<VaccinationRecord> recordsFor(AppUser user) {
    if (user.role == Role.campaignCoordinator) return records;
    if (user.role == Role.brigadeCoordinator) {
      return records
          .where((record) => user.sectorIds.contains(record.sectorId))
          .toList();
    }
    return records.where((record) => record.vaccinatorId == user.id).toList();
  }

  String sectorName(String id) =>
      sectors.where((sector) => sector.id == id).firstOrNull?.name ?? 'Sector';

  String userName(String id) =>
      users.where((user) => user.id == id).firstOrNull?.fullName ?? 'Usuario';

  void _seedData() {
    sectors
      ..clear()
      ..addAll(const [
        Sector(id: 's1', name: 'La Floresta', zone: 'Norte'),
        Sector(id: 's2', name: 'El Batán', zone: 'Centro norte'),
        Sector(id: 's3', name: 'Solanda', zone: 'Sur'),
        Sector(id: 's4', name: 'Quitumbe', zone: 'Sur'),
      ]);
    users
      ..clear()
      ..addAll([
        AppUser(
          id: 'u1',
          cedula: '1711111111',
          names: 'Ana',
          lastNames: 'Campaña',
          phone: '0991111111',
          email: 'campana@demo.com',
          role: Role.campaignCoordinator,
          password: initialPassword,
          mustChangePassword: true,
          sectorIds: const ['s1', 's2', 's3', 's4'],
        ),
        AppUser(
          id: 'u2',
          cedula: '1722222222',
          names: 'Bruno',
          lastNames: 'Brigada',
          phone: '0992222222',
          email: 'brigada@demo.com',
          role: Role.brigadeCoordinator,
          password: initialPassword,
          mustChangePassword: true,
          sectorIds: const ['s1', 's2'],
        ),
        AppUser(
          id: 'u3',
          cedula: '1733333333',
          names: 'Valeria',
          lastNames: 'Vacunadora',
          phone: '0993333333',
          email: 'vacunador@demo.com',
          role: Role.vaccinator,
          password: initialPassword,
          mustChangePassword: true,
          sectorIds: const ['s1'],
        ),
      ]);
  }
}

class VaccinationApp extends StatefulWidget {
  const VaccinationApp({super.key});

  @override
  State<VaccinationApp> createState() => _VaccinationAppState();
}

class _VaccinationAppState extends State<VaccinationApp> {
  LocalRepository? repository;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final repo = LocalRepository();
    await repo.load();
    setState(() => repository = repo);
  }

  @override
  Widget build(BuildContext context) {
    final repo = repository;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Vacunación Canina y Felina',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff1e7f67),
          brightness: Brightness.light,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          filled: true,
        ),
        useMaterial3: true,
      ),
      home: repo == null ? const SplashScreen() : LoginScreen(repository: repo),
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.repository});

  final LocalRepository repository;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController(text: 'campana@demo.com');
  final password = TextEditingController(text: LocalRepository.initialPassword);
  bool loading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.vaccines,
                    size: 64,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Campaña de Vacunación',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Canina y Felina',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Correo electrónico',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: password,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Contraseña'),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: loading ? null : _login,
                    icon: loading
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.login),
                    label: const Text('Iniciar sesión'),
                  ),
                  TextButton.icon(
                    onPressed: _recoverPassword,
                    icon: const Icon(Icons.mail_outline),
                    label: const Text('Recuperar contraseña'),
                  ),
                  const SizedBox(height: 12),
                  const CredentialsCard(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _login() async {
    setState(() => loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    final user = widget.repository.login(email.text, password.text);
    setState(() => loading = false);
    if (user == null) {
      _snack('Credenciales incorrectas');
      return;
    }
    final next = user.mustChangePassword
        ? ChangePasswordScreen(repository: widget.repository)
        : HomeScreen(repository: widget.repository);
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => next));
  }

  void _recoverPassword() {
    final user = widget.repository.users
        .where((item) => item.email == email.text.trim())
        .firstOrNull;
    _snack(
      user == null
          ? 'No existe una cuenta con ese correo.'
          : 'Se envió un enlace de recuperación a ${user.email}.',
    );
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class CredentialsCard extends StatelessWidget {
  const CredentialsCard({super.key});

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 13);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Credenciales de prueba',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 6),
            Text('campana@demo.com / Ecuador2026.', style: style),
            Text('brigada@demo.com / Ecuador2026.', style: style),
            Text('vacunador@demo.com / Ecuador2026.', style: style),
          ],
        ),
      ),
    );
  }
}

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, required this.repository});

  final LocalRepository repository;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final password = TextEditingController();
  final confirm = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cambio obligatorio')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Crea una nueva contraseña para continuar.'),
                const SizedBox(height: 16),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Nueva contraseña',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirm,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirmar contraseña',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.lock_reset),
                  label: const Text('Guardar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (password.text.length < 6 || password.text != confirm.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'La contraseña debe coincidir y tener al menos 6 caracteres.',
          ),
        ),
      );
      return;
    }
    await widget.repository.changePassword(password.text);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => HomeScreen(repository: widget.repository),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.repository});

  final LocalRepository repository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final user = widget.repository.currentUser!;
    final pages = [
      DashboardView(repository: widget.repository),
      RecordsView(repository: widget.repository),
      if (user.role != Role.vaccinator)
        UsersView(repository: widget.repository),
      if (user.role == Role.campaignCoordinator)
        SectorsView(repository: widget.repository),
    ];
    final destinations = [
      const NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard),
        label: 'Dashboard',
      ),
      const NavigationDestination(
        icon: Icon(Icons.list_alt_outlined),
        selectedIcon: Icon(Icons.list_alt),
        label: 'Registros',
      ),
      if (user.role != Role.vaccinator)
        const NavigationDestination(
          icon: Icon(Icons.group_outlined),
          selectedIcon: Icon(Icons.group),
          label: 'Usuarios',
        ),
      if (user.role == Role.campaignCoordinator)
        const NavigationDestination(
          icon: Icon(Icons.map_outlined),
          selectedIcon: Icon(Icons.map),
          label: 'Sectores',
        ),
    ];

    return AnimatedBuilder(
      animation: widget.repository,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(user.fullName),
            actions: [
              IconButton(
                tooltip: 'Sincronizar',
                onPressed: () async {
                  await widget.repository.syncPending();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Registros pendientes sincronizados.'),
                    ),
                  );
                },
                icon: const Icon(Icons.cloud_sync_outlined),
              ),
              IconButton(
                tooltip: 'Cerrar sesión',
                onPressed: () {
                  widget.repository.currentUser = null;
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) =>
                          LoginScreen(repository: widget.repository),
                    ),
                  );
                },
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          body: pages[index],
          bottomNavigationBar: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (value) => setState(() => index = value),
            destinations: destinations,
          ),
        );
      },
    );
  }
}

class DashboardView extends StatelessWidget {
  const DashboardView({super.key, required this.repository});

  final LocalRepository repository;

  @override
  Widget build(BuildContext context) {
    final user = repository.currentUser!;
    final records = repository.recordsFor(user);
    final dogs = records.where((item) => item.petType == 'Perro').length;
    final cats = records.where((item) => item.petType == 'Gato').length;
    final pending = records.where((item) => !item.synced).length;
    final stats = [
      ('Total', records.length, Icons.vaccines),
      ('Perros', dogs, Icons.pets),
      ('Gatos', cats, Icons.cruelty_free),
      ('Pendientes', pending, Icons.sync_problem),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(user.role.label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: stats
              .map(
                (item) =>
                    StatTile(label: item.$1, value: item.$2, icon: item.$3),
              )
              .toList(),
        ),
        const SizedBox(height: 20),
        SectionTitle(title: 'Vacunaciones por sector'),
        ...repository.sectorsFor(user).map((sector) {
          final count = records
              .where((item) => item.sectorId == sector.id)
              .length;
          return ProgressRow(
            label: sector.name,
            value: count,
            max: max(records.length, 1),
          );
        }),
        const SizedBox(height: 20),
        SectionTitle(title: 'Vacunaciones por vacunador'),
        ...repository.users.where((item) => item.role == Role.vaccinator).map((
          vaccinator,
        ) {
          final count = records
              .where((item) => item.vaccinatorId == vaccinator.id)
              .length;
          return ProgressRow(
            label: vaccinator.fullName,
            value: count,
            max: max(records.length, 1),
          );
        }),
      ],
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 158,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              Text('$value', style: Theme.of(context).textTheme.headlineSmall),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}

class ProgressRow extends StatelessWidget {
  const ProgressRow({
    super.key,
    required this.label,
    required this.value,
    required this.max,
  });

  final String label;
  final int value;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label)),
              Text('$value'),
            ],
          ),
          const SizedBox(height: 5),
          LinearProgressIndicator(value: value / max),
        ],
      ),
    );
  }
}

class RecordsView extends StatelessWidget {
  const RecordsView({super.key, required this.repository});

  final LocalRepository repository;

  @override
  Widget build(BuildContext context) {
    final user = repository.currentUser!;
    final records = repository.recordsFor(user);
    return Scaffold(
      body: records.isEmpty
          ? const Center(child: Text('Todavía no hay registros.'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemBuilder: (context, index) {
                final record = records[index];
                final canEdit =
                    user.role == Role.brigadeCoordinator ||
                    record.vaccinatorId == user.id;
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  tileColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest,
                  leading: CircleAvatar(
                    child: Text(record.petType.characters.first),
                  ),
                  title: Text('${record.petName} - ${record.vaccine}'),
                  subtitle: Text(
                    '${record.ownerName}\n${repository.sectorName(record.sectorId)} - ${record.synced ? 'Sincronizado' : 'Pendiente'}',
                  ),
                  isThreeLine: true,
                  trailing: canEdit ? const Icon(Icons.edit) : null,
                  onTap: canEdit
                      ? () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => RecordFormScreen(
                              repository: repository,
                              record: record,
                            ),
                          ),
                        )
                      : null,
                );
              },
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemCount: records.length,
            ),
      floatingActionButton: user.role == Role.vaccinator
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => RecordFormScreen(repository: repository),
                ),
              ),
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Registrar'),
            )
          : null,
    );
  }
}

class RecordFormScreen extends StatefulWidget {
  const RecordFormScreen({super.key, required this.repository, this.record});

  final LocalRepository repository;
  final VaccinationRecord? record;

  @override
  State<RecordFormScreen> createState() => _RecordFormScreenState();
}

class _RecordFormScreenState extends State<RecordFormScreen> {
  final formKey = GlobalKey<FormState>();
  final ownerName = TextEditingController();
  final ownerCedula = TextEditingController();
  final ownerPhone = TextEditingController();
  final petName = TextEditingController();
  final petAge = TextEditingController();
  final vaccine = TextEditingController(text: 'Rabia');
  final notes = TextEditingController();
  String petType = 'Perro';
  String petSex = 'Macho';
  String? sectorId;
  String photoPath = '';
  double? latitude;
  double? longitude;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final record = widget.record;
    sectorId =
        record?.sectorId ??
        widget.repository.sectorsFor(widget.repository.currentUser!).first.id;
    if (record != null) {
      ownerName.text = record.ownerName;
      ownerCedula.text = record.ownerCedula;
      ownerPhone.text = record.ownerPhone;
      petName.text = record.petName;
      petAge.text = record.petAge;
      vaccine.text = record.vaccine;
      notes.text = record.notes;
      petType = record.petType;
      petSex = record.petSex;
      photoPath = record.photoPath;
      latitude = record.latitude;
      longitude = record.longitude;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sectors = widget.repository.sectorsFor(
      widget.repository.currentUser!,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.record == null ? 'Registrar vacunación' : 'Corregir registro',
        ),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              initialValue: sectorId,
              decoration: const InputDecoration(labelText: 'Sector'),
              items: sectors
                  .map(
                    (sector) => DropdownMenuItem(
                      value: sector.id,
                      child: Text(sector.name),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => sectorId = value),
            ),
            const SizedBox(height: 12),
            RequiredField(
              controller: ownerName,
              label: 'Nombre del propietario',
            ),
            RequiredField(
              controller: ownerCedula,
              label: 'Cédula del propietario',
              keyboardType: TextInputType.number,
            ),
            RequiredField(
              controller: ownerPhone,
              label: 'Teléfono',
              keyboardType: TextInputType.phone,
            ),
            DropdownButtonFormField<String>(
              initialValue: petType,
              decoration: const InputDecoration(labelText: 'Tipo de mascota'),
              items: const [
                DropdownMenuItem(value: 'Perro', child: Text('Perro')),
                DropdownMenuItem(value: 'Gato', child: Text('Gato')),
              ],
              onChanged: (value) => setState(() => petType = value!),
            ),
            const SizedBox(height: 12),
            RequiredField(controller: petName, label: 'Nombre de la mascota'),
            RequiredField(controller: petAge, label: 'Edad aproximada'),
            DropdownButtonFormField<String>(
              initialValue: petSex,
              decoration: const InputDecoration(labelText: 'Sexo'),
              items: const [
                DropdownMenuItem(value: 'Macho', child: Text('Macho')),
                DropdownMenuItem(value: 'Hembra', child: Text('Hembra')),
              ],
              onChanged: (value) => setState(() => petSex = value!),
            ),
            const SizedBox(height: 12),
            RequiredField(controller: vaccine, label: 'Vacuna aplicada'),
            TextField(
              controller: notes,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Observaciones'),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: busy ? null : _takePhoto,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(
                    photoPath.isEmpty
                        ? 'Capturar fotografía'
                        : 'Fotografía lista',
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: busy ? null : _captureLocation,
                  icon: const Icon(Icons.my_location_outlined),
                  label: Text(latitude == null ? 'Capturar GPS' : 'GPS listo'),
                ),
              ],
            ),
            if (photoPath.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const SizedBox(
                    height: 120,
                    child: Center(child: Icon(Icons.photo, size: 42)),
                  ),
                ),
              ),
            if (latitude != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'Ubicación: ${latitude!.toStringAsFixed(6)}, ${longitude!.toStringAsFixed(6)}',
                ),
              ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: busy ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Guardar registro'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _takePhoto() async {
    setState(() => busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    setState(() {
      photoPath = 'captura_${DateTime.now().millisecondsSinceEpoch}.jpg';
      busy = false;
    });
    _snack('Fotografía registrada en modo demostración.');
  }

  Future<void> _captureLocation() async {
    setState(() => busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final jitter = Random().nextDouble() / 1000;
    setState(() {
      latitude = -0.180653 + jitter;
      longitude = -78.467834 - jitter;
      busy = false;
    });
    _snack('GPS capturado en modo demostración.');
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;
    if (photoPath.isEmpty || latitude == null || longitude == null) {
      _snack('La fotografía y la ubicación GPS son obligatorias.');
      return;
    }
    final user = widget.repository.currentUser!;
    final existing = widget.record;
    final record = existing == null
        ? VaccinationRecord(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            ownerName: ownerName.text.trim(),
            ownerCedula: ownerCedula.text.trim(),
            ownerPhone: ownerPhone.text.trim(),
            petType: petType,
            petName: petName.text.trim(),
            petAge: petAge.text.trim(),
            petSex: petSex,
            vaccine: vaccine.text.trim(),
            notes: notes.text.trim(),
            photoPath: photoPath,
            latitude: latitude!,
            longitude: longitude!,
            dateTime: DateTime.now(),
            sectorId: sectorId!,
            vaccinatorId: user.id,
            synced: false,
          )
        : existing.copyWith(
            ownerName: ownerName.text.trim(),
            ownerCedula: ownerCedula.text.trim(),
            ownerPhone: ownerPhone.text.trim(),
            petType: petType,
            petName: petName.text.trim(),
            petAge: petAge.text.trim(),
            petSex: petSex,
            vaccine: vaccine.text.trim(),
            notes: notes.text.trim(),
            photoPath: photoPath,
            latitude: latitude,
            longitude: longitude,
            sectorId: sectorId,
            synced: false,
          );
    await widget.repository.saveRecord(record);
    if (!mounted) return;
    Navigator.pop(context);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class UsersView extends StatelessWidget {
  const UsersView({super.key, required this.repository});

  final LocalRepository repository;

  @override
  Widget build(BuildContext context) {
    final current = repository.currentUser!;
    final visible = repository.users.where((user) {
      if (current.role == Role.campaignCoordinator) {
        return user.role == Role.brigadeCoordinator;
      }
      return user.role == Role.vaccinator &&
          user.sectorIds.any(current.sectorIds.contains);
    }).toList();
    return Scaffold(
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemBuilder: (context, index) {
          final user = visible[index];
          return ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(user.fullName),
            subtitle: Text('${user.email}\n${user.role.label}'),
            isThreeLine: true,
          );
        },
        separatorBuilder: (_, _) => const Divider(),
        itemCount: visible.length,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => UserFormScreen(repository: repository),
          ),
        ),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Crear usuario'),
      ),
    );
  }
}

class UserFormScreen extends StatefulWidget {
  const UserFormScreen({super.key, required this.repository});

  final LocalRepository repository;

  @override
  State<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends State<UserFormScreen> {
  final formKey = GlobalKey<FormState>();
  final cedula = TextEditingController();
  final names = TextEditingController();
  final lastNames = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final selectedSectors = <String>{};

  @override
  Widget build(BuildContext context) {
    final current = widget.repository.currentUser!;
    final role = current.role == Role.campaignCoordinator
        ? Role.brigadeCoordinator
        : Role.vaccinator;
    final sectors = widget.repository.sectorsFor(current);
    return Scaffold(
      appBar: AppBar(title: Text('Crear ${role.label.toLowerCase()}')),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            RequiredField(
              controller: cedula,
              label: 'Cédula',
              keyboardType: TextInputType.number,
            ),
            RequiredField(controller: names, label: 'Nombres'),
            RequiredField(controller: lastNames, label: 'Apellidos'),
            RequiredField(
              controller: phone,
              label: 'Teléfono',
              keyboardType: TextInputType.phone,
            ),
            RequiredField(
              controller: email,
              label: 'Correo electrónico',
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 8),
            const SectionTitle(title: 'Sectores asignados'),
            ...sectors.map(
              (sector) => CheckboxListTile(
                value: selectedSectors.contains(sector.id),
                title: Text(sector.name),
                subtitle: Text(sector.zone),
                onChanged: (value) {
                  setState(() {
                    if (value ?? false) {
                      selectedSectors.add(sector.id);
                    } else {
                      selectedSectors.remove(sector.id);
                    }
                  });
                },
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _save(role),
              icon: const Icon(Icons.save_outlined),
              label: const Text('Guardar usuario'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save(Role role) async {
    if (!formKey.currentState!.validate()) return;
    if (selectedSectors.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona al menos un sector.')),
      );
      return;
    }
    await widget.repository.addUser(
      cedula: cedula.text,
      names: names.text,
      lastNames: lastNames.text,
      phone: phone.text,
      email: email.text,
      role: role,
      sectorIds: selectedSectors.toList(),
    );
    if (mounted) Navigator.pop(context);
  }
}

class SectorsView extends StatelessWidget {
  const SectorsView({super.key, required this.repository});

  final LocalRepository repository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemBuilder: (context, index) {
          final sector = repository.sectors[index];
          return ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.location_city_outlined),
            ),
            title: Text(sector.name),
            subtitle: Text(sector.zone),
          );
        },
        separatorBuilder: (_, _) => const Divider(),
        itemCount: repository.sectors.length,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => SectorFormScreen(repository: repository),
          ),
        ),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Crear sector'),
      ),
    );
  }
}

class SectorFormScreen extends StatefulWidget {
  const SectorFormScreen({super.key, required this.repository});

  final LocalRepository repository;

  @override
  State<SectorFormScreen> createState() => _SectorFormScreenState();
}

class _SectorFormScreenState extends State<SectorFormScreen> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final zone = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear sector')),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            RequiredField(controller: name, label: 'Nombre del sector'),
            RequiredField(controller: zone, label: 'Zona'),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Guardar sector'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;
    await widget.repository.addSector(name.text, zone.text);
    if (mounted) Navigator.pop(context);
  }
}

class RequiredField extends StatelessWidget {
  const RequiredField({
    super.key,
    required this.controller,
    required this.label,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label),
        validator: (value) => (value == null || value.trim().isEmpty)
            ? 'Campo obligatorio'
            : null,
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}
