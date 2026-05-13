import 'package:flutter/material.dart';
import '../models/prayer_models.dart';
import '../database.dart';

class PrayerParticipantsScreen extends StatefulWidget {
  final String prayerId;
  final String hostId; // Pass the UID of the person who created the prayer

  const PrayerParticipantsScreen({
    super.key,
    required this.prayerId,
    required this.hostId,
  });

  @override
  State<PrayerParticipantsScreen> createState() =>
      _PrayerParticipantsScreenState();
}

class _PrayerParticipantsScreenState extends State<PrayerParticipantsScreen> {
  // Local state to simulate participant data
  List<String> _participantIds = [];
  int _highlightCount = 0;
  int _expHighlightCount = 0;
  final Map<String, User> _userCache = {};

  @override
  void initState() {
    super.initState();
    _refreshParticipants();
  }

  void _refreshParticipants() async {
    final event = await Database.getEvent(widget.prayerId);
    if (event != null) {
      final now = DateTime.now();
      final prayerStartTime = event.dateTime; 
      
      if (now.difference(prayerStartTime).inHours >= 2) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("This prayer has ended. Participants will be rewarded shortly!")),
          );
          Navigator.pop(context);
        }
        return;
      }

      // Pre-fetch all user data in parallel for synchronous access in build()
      final futures = event.participantIds.map((id) => Database.getUser(id));
      final users = await Future.wait(futures);
      for (var user in users) {
        if (user != null) {
          _userCache[user.id] = user;
        }
      }
      if (mounted) {
        setState(() {
          _participantIds = List.from(event.participantIds);
          _highlightCount = event.highlightCount;
          _expHighlightCount = event.expHighlightCount;
        });
      }
    }
  }

  void _changeHighlightCount() async {
    final event = await Database.getEvent(widget.prayerId);
    if (event == null) return;

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (context) {
        int tempCount = event.highlightCount;
        int tempExpCount = event.expHighlightCount;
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
                    IconButton(
                        onPressed: tempCount > 0
                            ? () => setDialogState(() => tempCount--)
                            : null,
                        icon: const Icon(Icons.remove)),
                    Text("$tempCount",
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold)),
                    IconButton(
                        onPressed: () => setDialogState(() => tempCount++),
                        icon: const Icon(Icons.add)),
                  ],
                ),
                const SizedBox(height: 16),
                const Text("Lowest Experienced Count:"),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                        onPressed: tempExpCount > 0
                            ? () => setDialogState(() => tempExpCount--)
                            : null,
                        icon: const Icon(Icons.remove)),
                    Text("$tempExpCount",
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold)),
                    IconButton(
                        onPressed: () => setDialogState(() => tempExpCount++),
                        icon: const Icon(Icons.add)),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel")),
            ElevatedButton(
                onPressed: () async {
                  event.highlightCount = tempCount;
                  event.expHighlightCount = tempExpCount;
                  await Database.updateEvent(event);
                  if (context.mounted) {
                    setState(() {
                      _highlightCount = tempCount;
                      _expHighlightCount = tempExpCount;
                    });
                    Navigator.pop(context);
                  }
                },
                child: const Text("Save")),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = currentUser.id;
    final bool isHost = currentUserId == widget.hostId;

    // 1. Sort all participants strictly by lowest prayer count
    final List<String> displayList = List.from(_participantIds);
    displayList.sort((a, b) => (_userCache[a]?.prayerCount ?? 0)
        .compareTo(_userCache[b]?.prayerCount ?? 0));

    // 2. Logic: Determine who gets highlighted
    final Set<String> highlighted = {};

    // First, fulfill experienced requirement from the pool
    final expPool = displayList
        .where((id) => _userCache[id]?.experience == true)
        .toList();
    for (int i = 0; i < _expHighlightCount && i < expPool.length; i++) {
      highlighted.add(expPool[i]);
    }

    // Second, fulfill total requirement (Total) from the sorted list
    for (var id in displayList) {
      if (highlighted.length >= _highlightCount) {
        break;
      }
      highlighted.add(id);
    }

    // 3. Move highlighted users to the top, maintaining prayer count order
    displayList.sort((a, b) {
      bool aH = highlighted.contains(a);
      bool bH = highlighted.contains(b);
      if (aH != bH) return aH ? -1 : 1;
      return (_userCache[a]?.prayerCount ?? 0)
          .compareTo(_userCache[b]?.prayerCount ?? 0);
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text("Prayer Sign-ups"),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: Colors.white, // Opaque background
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                const Text("Participants",
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                if (isHost)
                  IconButton(
                    icon: const Icon(Icons.settings, size: 20),
                    onPressed: _changeHighlightCount,
                  ),
              ],
            ),
          ),
          Expanded(
            child: displayList.isEmpty
                ? const Center(child: Text("No one has signed up yet."))
                : ListView.builder(
                    itemCount: displayList.length,
                    itemBuilder: (context, index) {
                      final participantId = displayList[index];
                      final user = _userCache[participantId];
                      final displayName = user?.name ?? participantId;
                      final prayerCount = user?.prayerCount ?? 0;
                      final bool shouldHighlight =
                          highlighted.contains(participantId);

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeInOut,
                        color: shouldHighlight
                            ? Colors.green.shade100
                            : Colors.transparent,
                        child: ListTile(
                          leading: const Icon(Icons.person),
                          title: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                    text: displayName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold)),
                                TextSpan(
                                  text: " ($prayerCount prayers)",
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                      fontWeight: FontWeight.normal),
                                ),
                              ],
                            ),
                          ),
                          // Only the host sees the remove button
                          trailing: isHost
                              ? IconButton(
                                  icon: const Icon(Icons.person_remove,
                                      color: Colors.red),
                                  onPressed: () =>
                                      _confirmAndRemove(context, participantId),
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
  }

  Future<void> _confirmAndRemove(
      BuildContext context, String participantId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Remove Participant"),
        content: const Text(
            "Are you sure you want to remove this person from the prayer signup list?"),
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

    if (confirmed == true && context.mounted) {
      await _removeParticipant(context, participantId);
    }
  }

  Future<void> _removeParticipant(
      BuildContext context, String participantId) async {
    final event = await Database.getEvent(widget.prayerId);

    if (event != null) {
      // Remove from the database list
      event.participantIds.remove(participantId);
      await Database.updateEvent(event);

      if (mounted) {
        setState(() {
          _participantIds.remove(participantId);
        });
      }
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Participant removed from prayer.")),
      );
    }
  }
}
