import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../models/alarm_model.dart';
import '../services/alarm_service.dart';
import '../core/accessibility/accessibility_helper.dart';
import '../widgets/main_scaffold.dart';

class AlarmScreen extends StatefulWidget {
  const AlarmScreen({super.key});

  @override
  State<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<AlarmScreen> {
  final AlarmService _alarmService = AlarmService();
  final AccessibilityHelper _accessibilityHelper = AccessibilityHelper();
  List<AlarmModel> _alarms = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeAlarms();
  }

  Future<void> _initializeAlarms() async {
    await _alarmService.initialize();
    if (mounted) {
      setState(() {
        _alarms = _alarmService.alarms;
        _isLoading = false;
      });
    }

    _alarmService.alarmStream.listen((alarms) {
      if (mounted) {
        setState(() {
          _alarms = alarms;
        });
      }
    });

    await _accessibilityHelper.speak('Halaman Alarm. Anda memiliki ${_alarms.length} alarm terdaftar.');
  }

  Future<void> _openCreateScreen({AlarmModel? alarm}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AlarmCreateScreen(
          alarm: alarm,
          onSave: (time, label, days) async {
            if (alarm == null) {
              await _alarmService.addAlarm(time: time, label: label, days: days);
              await _accessibilityHelper.speak('Alarm berhasil ditambahkan');
            } else {
              await _alarmService.updateAlarm(alarm.copyWith(
                time: time,
                label: label,
                days: days,
              ));
              await _accessibilityHelper.speak('Alarm berhasil diperbarui');
            }
          },
        ),
      ),
    );
  }

  Future<void> _toggleAlarm(AlarmModel alarm) async {
    await _alarmService.toggleAlarm(alarm.id);
    final status = !alarm.isActive ? 'dinyalakan' : 'dimatikan';
    await _accessibilityHelper.speak('Alarm ${alarm.label} $status');
  }

  @override
  Widget build(BuildContext context) {
    return MainScaffold(
      showBackButton: true,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)))
          : Column(
              children: [
                const SizedBox(height: 24),
                // Title "Plant Alarm ⏰" — TIDAK const karena ada Image.asset
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Plant',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF4CAF50),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Alarm',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF5C6BC0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Image.asset(
                      'assets/images/icons/jam.png',
                      width: 32,
                      height: 32,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                
                // Tambah + Button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () => _openCreateScreen(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF64DD17),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        elevation: 2,
                      ),
                      child: const Text(
                        'Tambah +',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                
                // Alarms List Container
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20.0),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 10,
                          offset: Offset(0, -2),
                        )
                      ],
                    ),
                    child: _alarms.isEmpty
                        ? const Center(
                            child: Text(
                              'Belum Ada Alarm',
                              style: TextStyle(color: Colors.grey, fontSize: 18),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(20),
                            itemCount: _alarms.length,
                            itemBuilder: (context, index) {
                              final alarm = _alarms[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 24.0),
                                child: InkWell(
                                  onTap: () => _openCreateScreen(alarm: alarm),
                                  child: Row(
                                    children: [
                                      Text(
                                        alarm.formattedTime,
                                        style: const TextStyle(
                                          fontSize: 28,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        alarm.label,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      CupertinoSwitch(
                                        value: alarm.isActive,
                                        onChanged: (val) => _toggleAlarm(alarm),
                                        activeColor: const Color(0xFF4CAF50),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
    );
  }
}

class AlarmCreateScreen extends StatefulWidget {
  final AlarmModel? alarm;
  final Function(TimeOfDay, String, List<int>) onSave;

  const AlarmCreateScreen({super.key, this.alarm, required this.onSave});

  @override
  State<AlarmCreateScreen> createState() => _AlarmCreateScreenState();
}

class _AlarmCreateScreenState extends State<AlarmCreateScreen> {
  late TimeOfDay selectedTime;
  late String label;
  late List<int> selectedDays;

  final List<String> dayNamesRow1 = ['Sen', 'Sel', 'Rab', 'Kam'];
  final List<String> dayNamesRow2 = ['Jum', 'Sab', 'Min'];
  
  final Map<String, int> dayMap = {
    'Sen': 1, 'Sel': 2, 'Rab': 3, 'Kam': 4,
    'Jum': 5, 'Sab': 6, 'Min': 7
  };

  @override
  void initState() {
    super.initState();
    selectedTime = widget.alarm?.time ?? TimeOfDay.now();
    label = widget.alarm?.label ?? 'Siram Cabe';
    selectedDays = widget.alarm?.days ?? [DateTime.now().weekday];
  }

  void _editLabel() {
    final controller = TextEditingController(text: label);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Label'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Masukkan label alarm'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                label = controller.text.trim().isEmpty ? 'Alarm' : controller.text;
              });
              Navigator.pop(context);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MainScaffold(
      showBackButton: true,
      body: Column(
        children: [
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(24.0),
              padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 4))
                ],
              ),
              child: Column(
                children: [
                  // Time Picker
                  SizedBox(
                    height: 200,
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.time,
                      use24hFormat: true,
                      initialDateTime: DateTime(2000, 1, 1, selectedTime.hour, selectedTime.minute),
                      onDateTimeChanged: (DateTime newTime) {
                        setState(() {
                          selectedTime = TimeOfDay(hour: newTime.hour, minute: newTime.minute);
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 32),
                  
                  // Days Selection Row 1
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: dayNamesRow1.map((d) => _buildDayButton(d)).toList(),
                  ),
                  const SizedBox(height: 12),
                  // Days Selection Row 2
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: dayNamesRow2.map((d) => _buildDayButton(d)).toList(),
                  ),
                  
                  const SizedBox(height: 48),
                  
                  // Suara
                  ListTile(
                    title: const Text('Suara', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                    trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Pilihan suara belum tersedia')),
                      );
                    },
                  ),
                  
                  // Label
                  ListTile(
                    title: const Text('Label', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(fontSize: 14, color: Colors.grey, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.chevron_right, color: Colors.grey),
                      ],
                    ),
                    onTap: _editLabel,
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        if (selectedDays.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Pilih minimal satu hari!')),
                          );
                          return;
                        }
                        widget.onSave(selectedTime, label, selectedDays);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF64DD17),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: const Text(
                        'Simpan',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayButton(String dayName) {
    final dayInt = dayMap[dayName]!;
    final isSelected = selectedDays.contains(dayInt);
    
    return GestureDetector(
      onTap: () {
        setState(() {
          if (isSelected) {
            selectedDays.remove(dayInt);
          } else {
            selectedDays.add(dayInt);
          }
        });
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF64DD17) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          dayName,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: isSelected ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }
}
