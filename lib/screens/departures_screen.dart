import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n.dart';
import '../models/models.dart';
import '../models/stats.dart' as stats;
import '../state/app_data.dart';
import '../state/flight_timer.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import 'plus_screen.dart';
import 'ticket_editor.dart';

/// Focus Rooms: who is focusing now, and this week's ranking.
class DeparturesScreen extends StatefulWidget {
  const DeparturesScreen({super.key});
  @override
  State<DeparturesScreen> createState() => _DeparturesScreenState();
}

class _DeparturesScreenState extends State<DeparturesScreen> {
  String? _code;

  Future<void> _create() async {
    final data = context.read<AppData>();
    if (!data.canAddRoom) return openPlus(context);
    final name = await askText(
      context,
      title: context.sNow('createRoom'),
      label: context.sNow('roomName'),
      help: context.sNow('roomPrivacy'),
      yes: context.sNow('open'),
      error: context.sNow('needRoomName'),
    );
    if (name == null || !mounted) return;
    await attempt(context, () async {
      final room = await data.createRoom(name);
      if (mounted) setState(() => _code = room.code);
    });
  }

  Future<void> _join() async {
    final data = context.read<AppData>();
    if (!data.canAddRoom) return openPlus(context);
    final code = await askText(
      context,
      title: context.sNow('joinRoom'),
      label: context.sNow('roomCode'),
      help: context.sNow('roomPrivacy'),
      yes: context.sNow('join'),
      maxLength: 6,
      code: true,
      error: context.sNow('needCode'),
    );
    if (code == null || !mounted) return;
    if (await attempt(context, () => data.joinRoom(code)) && mounted) {
      setState(() => _code = code);
    }
  }

  Future<void> _menu(Room room) async {
    final data = context.read<AppData>(), mine = room.ownerId == data.uid;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: context.colors.page,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final r in data.rooms)
              if (r.code != room.code)
                ListTile(
                  leading: const Icon(Icons.meeting_room_outlined),
                  title: Text(r.name),
                  onTap: () => Navigator.pop(c, r.code),
                ),
            ListTile(
              leading: const Icon(Icons.add),
              title: Text(c.s('createRoom')),
              onTap: () => Navigator.pop(c, 'create'),
            ),
            ListTile(
              leading: const Icon(Icons.login),
              title: Text(c.s('joinRoom')),
              onTap: () => Navigator.pop(c, 'join'),
            ),
            ListTile(
              leading: Icon(mine ? Icons.delete_outline : Icons.logout),
              title: Text(c.s(mine ? 'closeRoom' : 'leave')),
              onTap: () => Navigator.pop(c, 'exit'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case 'create':
        await _create();
      case 'join':
        await _join();
      case 'exit':
        if (await confirm(
              context,
              context.sNow(mine ? 'closeAsk' : 'leaveAsk', {'name': room.name}),
              yes: context.sNow(mine ? 'closeRoom' : 'leave'),
            ) &&
            mounted) {
          await attempt(
            context,
            () => mine
                ? data.closeRoom(room)
                : data.removeFromRoom(room, data.uid!),
          );
        }
      default:
        setState(() => _code = choice);
    }
  }

  Future<void> _removeMember(Room room, Member m) async {
    final data = context.read<AppData>();
    if (await confirm(
          context,
          context.sNow('removeMember', {'name': m.name}),
          yes: context.sNow('remove'),
        ) &&
        mounted) {
      await attempt(context, () => data.removeFromRoom(room, m.uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AppData>(), c = context.colors;
    context.watch<FlightTimer>(); // keeps the minutes left up to date
    final now = data.now(), week = stats.weekKey(now);
    final room = data.rooms.isEmpty
        ? null
        : data.rooms.firstWhere(
            (r) => r.code == _code,
            orElse: () => data.rooms.first,
          );
    // Skip people who were removed but whose details have not gone yet.
    final members =
        [...?data.members[room?.code]]
            .where((m) => room!.memberIds.contains(m.uid))
            .toList()
          ..sort((a, b) => b.minutesIn(week).compareTo(a.minutesIn(week)));
    final flying = members.where((m) => m.isFlying(now)).toList();
    final resting = members.where((m) => !m.isFlying(now)).toList();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Stack(
          children: [
            Lounge([for (final m in resting.take(2)) m.avatar]),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                child: Semantics(
                  header: true,
                  child: Text(
                    context.s('departures'),
                    style: context.type.headlineMedium!.copyWith(
                      color: context.onArt,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: room == null
              ? EmptyNote(
                  context.s('noRooms'),
                  context.s('noRoomsBody'),
                  picture: false,
                  action: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton(
                        onPressed: _create,
                        child: Text(context.s('createRoom')),
                      ),
                      const SizedBox(height: 10),
                      QuietButton(
                        onPressed: _join,
                        child: Text(context.s('joinRoom')),
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                room.name,
                                style: context.type.titleMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                context.s('codeFlying', {
                                  'code': room.code,
                                  'n': '${flying.length}',
                                }),
                                style: context.type.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        QuietButton(
                          height: 48,
                          onPressed: () => SharePlus.instance.share(
                            ShareParams(
                              text: context.sNow('shareText', {
                                'name': room.name,
                                'code': room.code,
                              }),
                            ),
                          ),
                          child: Text(context.s('share')),
                        ),
                        IconButton(
                          onPressed: () => _menu(room),
                          tooltip: context.s('more'),
                          icon: const Icon(Icons.more_vert),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (flying.isEmpty)
                      Text(
                        context.s('nobodyFlying'),
                        style: context.type.bodyMedium!.copyWith(
                          color: c.muted,
                        ),
                      )
                    else
                      LayoutBuilder(
                        builder: (context, box) {
                          final w = (box.maxWidth - 16) / 3;
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final m in flying)
                                SizedBox(width: w, child: _FlyingCard(m, now)),
                            ],
                          );
                        },
                      ),
                    const SizedBox(height: 20),
                    SectionTitle(
                      context.s('ranking'),
                      right: context.s('rankingRight'),
                    ),
                    const SizedBox(height: 4),
                    for (final (i, m) in members.indexed)
                      _RankRow(
                        rank: i + 1,
                        member: m,
                        me: m.uid == data.uid,
                        minutes: m.minutesIn(week),
                        onRemove: room.ownerId == data.uid && m.uid != data.uid
                            ? () => _removeMember(room, m)
                            : null,
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _FlyingCard extends StatelessWidget {
  final Member m;
  final DateTime now;
  const _FlyingCard(this.m, this.now);
  @override
  Widget build(BuildContext context) {
    final left = (m.endsAt!.difference(now).inSeconds / 60).ceil();
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: ColoredBox(
        color: context.colors.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flyer(m.avatar),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 7, 6, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.name,
                    style: context.type.titleMedium!.copyWith(fontSize: 15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    m.subject ?? '',
                    style: context.type.bodySmall!.copyWith(fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${m.city}, ${context.s('min', {'n': '$left'})}',
                    style: context.type.bodyMedium!.copyWith(fontSize: 14),
                    maxLines: 1,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  final int rank, minutes;
  final Member member;
  final bool me;
  final VoidCallback? onRemove;
  const _RankRow({
    required this.rank,
    required this.member,
    required this.me,
    required this.minutes,
    this.onRemove,
  });
  @override
  Widget build(BuildContext context) {
    final weight = me ? FontWeight.w600 : FontWeight.w400;
    return InkWell(
      // The room's owner can tap a member to remove them.
      onTap: onRemove,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              child: Text('$rank', style: context.type.bodySmall),
            ),
            AvatarCircle(member.avatar),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                me ? context.s('you') : member.name,
                style: context.type.bodyLarge!.copyWith(fontWeight: weight),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              context.s(member.streak == 1 ? 'streakDay' : 'streakDays', {
                'n': '${member.streak}',
              }),
              style: context.type.bodySmall,
            ),
            SizedBox(
              width: 82,
              child: Text(
                context.s('min', {'n': '$minutes'}),
                textAlign: TextAlign.end,
                style: context.type.bodyLarge!.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
