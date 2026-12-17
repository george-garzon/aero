import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Initials avatars in every size, presence dots, a ring and a group that
/// collapses into "+N".
class AvatarPeopleDemo extends StatelessWidget {
  const AvatarPeopleDemo({super.key});

  static const _crew = ['Ana Ribeiro', 'Ben Okafor', 'Chen Wei', 'Dara Novak', 'Eli Haddad', 'Farah Aziz'];

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-6',
        children: [
          const AeroBox(
            className: 'row gap-3 items-end',
            children: [
              AeroAvatar(name: 'Ana Ribeiro', size: AeroAvatarSize.xs),
              AeroAvatar(name: 'Ben Okafor', size: AeroAvatarSize.sm, status: AeroAvatarStatus.online),
              AeroAvatar(name: 'Chen Wei', status: AeroAvatarStatus.away),
              AeroAvatar(name: 'Dara Novak', size: AeroAvatarSize.lg, status: AeroAvatarStatus.busy, ring: true),
            ],
          ),
          AeroBox(
            className: 'row gap-3 items-center',
            children: [
              AeroAvatarGroup(
                max: 4,
                semanticLabel: 'Travelling with',
                children: [for (final name in _crew) AeroAvatar(name: name)],
              ),
              const Flexible(child: AeroText('6 travellers', className: 'text-sm text-muted')),
            ],
          ),
          const AeroBox(
            className: 'row gap-3 items-center',
            children: [
              AeroAvatar(name: 'Lisbon', shape: AeroAvatarShape.rounded, size: AeroAvatarSize.lg),
              Flexible(
                child: AeroBox(
                  className: 'gap-0.5',
                  children: [
                    AeroText('Lisbon', className: 'font-semibold'),
                    AeroText('Rounded avatars suit places and teams', className: 'text-sm text-muted'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
