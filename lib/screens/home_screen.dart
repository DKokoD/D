import 'package:flutter/material.dart';

import '../database.dart';
import '../models/prayer_models.dart';
import 'calendar_screen.dart';
import 'event_details_screen.dart';
import 'account_settings_screen.dart';
import 'add_prayer_screen.dart';
import 'dart:async';

class HomeScreen extends StatefulWidget {
  final Future<void> Function() onLogout;

  const HomeScreen({super.key, required this.onLogout});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _selectedDay = _localMidnight(DateTime.now());
  List<PrayerEvent> _eventsForSelectedDay = [];
  bool _loading = true;

  static DateTime _localMidnight(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  Future<void> _loadEventsForSelectedDay() async {
    final events = await Database.getAllEvents();
    final dayKey = _localMidnight(_selectedDay);

    final filtered = events.where((e) {
      final eventKey = _localMidnight(e.dateTime);
      return eventKey == dayKey;
    }).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    if (!mounted) return;
    setState(() {
      _eventsForSelectedDay = filtered;
      _loading = false;
    });
  }

  void _setSelectedDay(DateTime day) {
    setState(() {
      _selectedDay = _localMidnight(day);
      _loading = true;
    });
    _loadEventsForSelectedDay();
  }

  @override
  void initState() {
    super.initState();
    _loadEventsForSelectedDay();
  }

  @override
  void dispose() {
    super.dispose();
  }

  String _formatPinnedDate(DateTime day) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return "${months[day.month - 1]} ${day.day}, ${day.year}";
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final amPm = dt.hour >= 12 ? "PM" : "AM";
    final minute = dt.minute.toString().padLeft(2, '0');
    return "$hour:$minute $amPm";
  }

  Future<void> _showAddPrayerWizard() async {
    await AddPrayerScreen.showWizard(context);
    _loadEventsForSelectedDay();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(_formatPinnedDate(_selectedDay)),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month, color: Colors.white),
            tooltip: "Open Calendar",
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) {
                  return SafeArea(
                    top: false,
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      height: MediaQuery.of(context).size.height * 0.75,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: CalendarScreen(
                          onDaySelected: (day) {
                            _setSelectedDay(day);
                            Navigator.of(context).pop();
                          },
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.white),
              child: Text(
                "Menu",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text("Home"),
              onTap: () {
                _setSelectedDay(DateTime.now());
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text("Account Settings"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AccountSettingsScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text("Logout"),
              onTap: () async {
                Navigator.pop(context);
                await widget.onLogout();
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddPrayerWizard,
        backgroundColor: const Color(0xFF1A237E),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _eventsForSelectedDay.isEmpty
                    ? const Center(
                        child: Text("No prayers scheduled for this day."))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _eventsForSelectedDay.length,
                        itemBuilder: (context, index) {
                          final event = _eventsForSelectedDay[index];
                          return Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: Colors.grey.shade200),
                            ),
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              title: Text(
                                event.title,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              subtitle: Text("${_formatTime(event.dateTime)} • Hosted by: ${event.hostName}"),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => EventDetailsScreen(event: event),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
