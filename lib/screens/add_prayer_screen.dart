import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../database.dart';
import '../models/prayer_models.dart';

class AddPrayerScreen extends StatefulWidget {
  const AddPrayerScreen({super.key});

  static Future<void> showWizard(BuildContext context) async {
    if (!context.mounted) return;

    final DateTime? selectedDate = await showDialog<DateTime>(
      context: context,
      builder: (context) {
        DateTime focused = DateTime.now();
        DateTime? selected = DateTime.now();
        DateTime? hovered;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Select Prayer Date", style: TextStyle(color: Color(0xFF1A237E), fontWeight: FontWeight.bold)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              content: SizedBox(
                width: 330,
                height: 450,
                child: TableCalendar(
                  firstDay: DateTime.now(),
                  lastDay: DateTime(2030, 12, 31),
                  focusedDay: focused,
                  rowHeight: 48,
                  currentDay: DateTime.now(),
                  selectedDayPredicate: (day) => isSameDay(selected, day),
                  onDaySelected: (sel, foc) => setDialogState(() { selected = sel; focused = foc; }),
                  onPageChanged: (foc) => setDialogState(() => focused = foc),
                  headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
                  calendarBuilders: CalendarBuilders(
                    selectedBuilder: (context, date, _) => _buildWizardDayCell(date, isSelected: true),
                    todayBuilder: (context, date, _) => _buildWizardDayCell(date, isToday: true, isSelected: isSameDay(date, selected)),
                    defaultBuilder: (context, date, _) {
                      final norm = DateTime(date.year, date.month, date.day);
                      return MouseRegion(
                        onEnter: (_) => setDialogState(() => hovered = norm),
                        onExit: (_) => setDialogState(() => hovered = null),
                        child: _buildWizardDayCell(date, isHovered: isSameDay(norm, hovered)),
                      );
                    },
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                TextButton(onPressed: selected == null ? null : () => Navigator.pop(context, selected), child: const Text("Next")),
              ],
            );
          },
        );
      },
    );

    if (selectedDate == null || !context.mounted) return;

    final pickedTime = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (pickedTime == null || !context.mounted) return;

    final String? prayerName = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text("Prayer Name", style: TextStyle(color: Color(0xFF1A237E), fontWeight: FontWeight.bold)),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(hintText: "Enter prayer title", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1A237E), foregroundColor: Colors.white),
              child: const Text("Add Prayer"),
            ),
          ],
        );
      },
    );

    if (prayerName == null || prayerName.trim().isEmpty) return;

    final startDateTime = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, pickedTime.hour, pickedTime.minute);

    final event = PrayerEvent(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: prayerName.trim(),
      dateTime: startDateTime,
      expireAt: startDateTime.add(const Duration(hours: 2)), // Logic for automatic increment
      creatorId: currentUser.id,
      hostName: currentUser.name,
    );

    await Database.insertEvent(event);
  }

  static Widget _buildWizardDayCell(DateTime day, {bool isSelected = false, bool isToday = false, bool isHovered = false}) {
    return Container(
      margin: const EdgeInsets.all(0.5),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF1A237E) : (isHovered ? Colors.grey.shade300 : Colors.transparent),
        border: Border.all(
          color: isSelected ? const Color(0xFF1A237E) : Colors.grey.shade300,
          width: 0.5,
        ),
      ),
      child: Stack(
        children: [
          Center(
            child: Text(
              '${day.day}',
              style: TextStyle(
                color: isSelected ? Colors.white : (isToday ? const Color(0xFF1A237E) : Colors.black87),
                fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  State<AddPrayerScreen> createState() => _AddPrayerScreenState();
}

class _AddPrayerScreenState extends State<AddPrayerScreen> {
  @override
  Widget build(BuildContext context) {
    // This screen can be used as a fallback or static entry point
    return const Scaffold(body: Center(child: Text("Use AddPrayerScreen.showWizard(context)")));
  }
}
