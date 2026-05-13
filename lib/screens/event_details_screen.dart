import 'package:flutter/material.dart';
import '../models/prayer_models.dart';
import '../database.dart';
import 'calendar_screen.dart';

class EventDetailsScreen extends StatefulWidget {
  final PrayerEvent event;
  const EventDetailsScreen({super.key, required this.event});

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  final Map<String, User> _userCache = {};

  Future<void> _confirmAndRemove(String participantId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Remove Participant"),
        content: const Text("Are you sure you want to remove this person from the prayer signup list?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Remove", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        widget.event.participantIds.remove(participantId);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Participant removed.")),
        );
      }
    }
  }

  void _changeHighlightCount() async {
    await showDialog(
      context: context,
      builder: (context) {
        int tempCount = widget.event.highlightCount;
        int tempExpCount = widget.event.expHighlightCount;
        return AlertDialog(
          title: const Text("Highlight Settings"),
          content: StatefulBuilder(
            builder: (context, setDialogState) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("Lowest Count:"),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(onPressed: tempCount > 0 ? () => setDialogState(() => tempCount--) : null, icon: const Icon(Icons.remove)),
                    Text("$tempCount", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    IconButton(onPressed: () => setDialogState(() => tempCount++), icon: const Icon(Icons.add)),
                  ],
                ),
                const SizedBox(height: 16),
                const Text("Lowest Experienced Count:"),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(onPressed: tempExpCount > 0 ? () => setDialogState(() => tempExpCount--) : null, icon: const Icon(Icons.remove)),
                    Text("$tempExpCount", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    IconButton(onPressed: () => setDialogState(() => tempExpCount++), icon: const Icon(Icons.add)),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(onPressed: () async {
              widget.event.highlightCount = tempCount;
              widget.event.expHighlightCount = tempExpCount;
              await Database.updateEvent(widget.event);
              if (context.mounted) {
                setState(() {});
                Navigator.pop(context);
              }
            }, child: const Text("Save")),
          ],
        );
      },
    );
  }

  Future<void> _fetchParticipantsData() async {
    for (String id in widget.event.participantIds) {
      if (!_userCache.containsKey(id)) {
        final user = await Database.getUser(id);
        if (user != null) _userCache[id] = user;
      }
    }
  }

  String _formatDate(DateTime day) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return "${months[day.month - 1]} ${day.day}, ${day.year}";
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final amPm = dt.hour >= 12 ? "PM" : "AM";
    final minute = dt.minute.toString().padLeft(2, '0');
    return "$hour:$minute $amPm";
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _fetchParticipantsData(),
      builder: (context, snapshot) {
        // Check if the current user is already in the participant list
        bool isSignedUp = widget.event.participantIds.contains(currentUser.id);
        bool isHost = currentUser.id == widget.event.creatorId;

        // 1. Sort all participants by prayer count (lowest first)
        final sortedParticipantIds = List<String>.from(widget.event.participantIds);
        sortedParticipantIds.sort((a, b) => (_userCache[a]?.prayerCount ?? 0)
            .compareTo(_userCache[b]?.prayerCount ?? 0));

        // 2. Determine who gets highlighted
        final Set<String> highlighted = {};
        
        // First, fulfill experienced requirement from the sorted pool
        final expPool = sortedParticipantIds.where((id) => _userCache[id]?.experience == true).toList();
        for (int i = 0; i < widget.event.expHighlightCount && i < expPool.length; i++) {
          highlighted.add(expPool[i]);
        }

        // Second, fulfill total requirement from the sorted list (filling remaining slots)
        for (var id in sortedParticipantIds) {
          if (highlighted.length >= widget.event.highlightCount) break;
          highlighted.add(id);
        }

        // 3. Move highlighted users to the top, maintaining prayer count order
        sortedParticipantIds.sort((a, b) {
          bool aH = highlighted.contains(a);
          bool bH = highlighted.contains(b);
          if (aH != bH) return aH ? -1 : 1;
          return (_userCache[a]?.prayerCount ?? 0)
              .compareTo(_userCache[b]?.prayerCount ?? 0);
        });

        if (snapshot.connectionState == ConnectionState.waiting && _userCache.isEmpty) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Prayer Details"),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent, // Prevents tint when scrolling
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month, color: Colors.blue),
            tooltip: "View Calendar",
            onPressed: () {
              Navigator.push(
                context,
                  MaterialPageRoute(
                    builder: (context) => const CalendarScreen(),
                  ),
              );
            },
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Solid white section for Card and Button
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.event.title,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.person, size: 20, color: Theme.of(context).colorScheme.primary),
                            const SizedBox(width: 8),
                            Text("Hosted by: ${widget.event.hostName}"),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.access_time, size: 20, color: Theme.of(context).colorScheme.primary),
                            const SizedBox(width: 8),
                            Text("${_formatDate(widget.event.dateTime)} at ${_formatTime(widget.event.dateTime)}"),
                          ],
                        ),
                if (isHost) ...[
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () async {
                      bool? confirm = await showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text("Remove Prayer"),
                          content: const Text("Are you sure you want to remove this prayer?"),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
                            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Remove", style: TextStyle(color: Colors.red))),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await Database.deleteEvent(widget.event.id);
                        if (context.mounted) Navigator.pop(context);
                      }
                    },
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    label: const Text("Remove Prayer", style: TextStyle(color: Colors.red)),
                  ),
                ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isSignedUp ? Colors.red.shade400 : Colors.green.shade600,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 54),
                  ),
                  onPressed: () async {
                    if (isSignedUp) {
                      widget.event.participantIds.remove(currentUser.id);
                    } else {
                      widget.event.participantIds.add(currentUser.id);
                    }
                    await Database.updateEvent(widget.event);
                    if (mounted) {
                      setState(() {});
                    }
                  },
                  child: Text(isSignedUp ? "Leave Prayer Group" : "Join Prayer Group"),
                ),
              ],
            ),
          ),
          // Solid white section for Participants header
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      "Participants (${widget.event.participantIds.length})",
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    if (isHost)
                      IconButton(
                        icon: const Icon(Icons.settings, size: 20),
                        onPressed: _changeHighlightCount,
                      ),
                  ],
                ),
                const Divider(height: 1),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: sortedParticipantIds.length,
              itemBuilder: (context, index) {
                final pId = sortedParticipantIds[index];
                final participantUser = _userCache[pId];
                final displayName = participantUser?.name ?? pId;
                final prayerCount = participantUser?.prayerCount ?? 0;

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeInOut,
                  color: highlighted.contains(pId) ? Colors.green.shade100 : Colors.transparent,
                  child: ListTile(
                    leading: CircleAvatar(child: Text(displayName[0].toUpperCase())),
                    title: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: pId == currentUser.id ? "You ($displayName)" : displayName,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(
                            text: " ($prayerCount prayers)",
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.normal),
                          ),
                        ],
                      ),
                    ),
                    trailing: isHost && pId != currentUser.id
                        ? IconButton(
                            icon: const Icon(Icons.person_remove, color: Colors.red),
                            onPressed: () => _confirmAndRemove(pId),
                          )
                        : null,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
      },
    );
  }
}
