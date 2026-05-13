import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../database.dart';
import '../models/prayer_models.dart';
import 'event_details_screen.dart';

class CalendarScreen extends StatefulWidget {
  final void Function(DateTime day)? onDaySelected;

  const CalendarScreen({
    super.key,
    this.onDaySelected,
  });

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  Map<DateTime, List<PrayerEvent>> _events = {};
  DateTime _focusedDay = _localMidnight(DateTime.now());
  DateTime? _selectedDay;
  DateTime? _hoveredDay;

  static DateTime _localMidnight(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _loadEvents();
  }

  void _loadEvents() async {
    final events = await Database.getAllEvents();
    final Map<DateTime, List<PrayerEvent>> eventMap = {};

    for (var event in events) {
      final date = _localMidnight(event.dateTime);
      eventMap[date] ??= [];
      eventMap[date]!.add(event);
    }

    if (!mounted) return;
    setState(() {
      _events = eventMap;
    });
  }

  List<PrayerEvent> _getEventsForDay(DateTime day) {
    final key = _localMidnight(day);
    return _events[key] ?? [];
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final amPm = dt.hour >= 12 ? "PM" : "AM";
    final minute = dt.minute.toString().padLeft(2, '0');
    return "$hour:$minute $amPm";
  }

  Widget _buildDayCell(
    BuildContext context,
    DateTime day, {
    required bool isSelected,
    required bool isToday,
    required bool isHovered,
  }) {
    final baseColor = isHovered ? Colors.grey.shade200 : Colors.white;

    return Container(
      margin: const EdgeInsets.all(0.5),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF1A237E) : baseColor,
        border: Border.all(
          color: isSelected ? Colors.blue.shade800 : Colors.grey.shade300,
          width: isSelected ? 2 : 0.5,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Center(
            child: Text(
              '${day.day}',
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? Colors.white : (isToday ? Colors.blue.shade700 : Colors.black87),
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("Church Calendar"),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          TableCalendar(
            firstDay: _localMidnight(DateTime(2020, 1, 1)),
            rowHeight: 64, // Ensures cells are square-ish
            lastDay: _localMidnight(DateTime(2030, 12, 31)),
            focusedDay: _focusedDay,
            calendarFormat: CalendarFormat.month,
            onPageChanged: (focusedDay) {
              setState(() {
                _focusedDay = focusedDay;
              });
            },
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
            ),
            daysOfWeekStyle: const DaysOfWeekStyle(
              weekdayStyle: TextStyle(fontWeight: FontWeight.bold),
              weekendStyle: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = _localMidnight(selectedDay);
                _focusedDay = focusedDay;
                _hoveredDay = null;
              });
              widget.onDaySelected?.call(_selectedDay!);
            },
            eventLoader: _getEventsForDay,
            calendarStyle: const CalendarStyle(
              weekendTextStyle: TextStyle(color: Colors.black87),
            ),
            calendarBuilders: CalendarBuilders(
              defaultBuilder: (context, day, focusedDay) {
                final normalized = _localMidnight(day);
                return MouseRegion(
                  onEnter: (_) {
                    if (!isSameDay(normalized, _selectedDay)) {
                      setState(() => _hoveredDay = normalized);
                    }
                  },
                  onExit: (_) {
                    if (isSameDay(normalized, _hoveredDay)) {
                      setState(() => _hoveredDay = null);
                    }
                  },
                  child: _buildDayCell(
                    context,
                    day,
                    isSelected: isSameDay(_selectedDay, day),
                    isToday: isSameDay(DateTime.now(), day),
                    isHovered: isSameDay(_hoveredDay, day),
                  ),
                );
              },
              selectedBuilder: (context, day, focusedDay) {
                return _buildDayCell(
                  context,
                  day,
                  isSelected: true,
                  isToday: isSameDay(DateTime.now(), day),
                  isHovered: false,
                );
              },
              todayBuilder: (context, day, focusedDay) {
                final normalized = _localMidnight(day);
                return MouseRegion(
                  onEnter: (_) {
                    if (!isSameDay(normalized, _selectedDay)) {
                      setState(() => _hoveredDay = normalized);
                    }
                  },
                  onExit: (_) {
                    if (isSameDay(normalized, _hoveredDay)) {
                      setState(() => _hoveredDay = null);
                    }
                  },
                  child: _buildDayCell(
                    context,
                    day,
                    isSelected: isSameDay(_selectedDay, day),
                    isToday: true,
                    isHovered: isSameDay(_hoveredDay, day),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _buildEventList(),
          ),
        ],
      ),
    );
  }

  Widget _buildEventList() {
    final events = _getEventsForDay(_selectedDay ?? _focusedDay);

    if (events.isEmpty) {
      return const Center(
        child: Text(
          "No prayers scheduled for this day.",
          style: TextStyle(color: Colors.grey, fontSize: 16),
        ),
      );
    }

    return ListView.builder(
      itemCount: events.length,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) {
        final event = events[index];
        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: ListTile(
            title: Text(
              event.title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text("${_formatTime(event.dateTime)} • Hosted by: ${event.hostName}"),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => EventDetailsScreen(event: event)),
            ),
          ),
        );
      },
    );
  }
}
