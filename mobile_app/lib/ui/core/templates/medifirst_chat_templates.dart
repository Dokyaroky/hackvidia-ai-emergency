import 'package:flutter/material.dart';

import '../medifirst_tokens.dart';

enum MedifirstChatSenderRole { medico, responder, user }

/// Reusable Chat Bubble matching Figma `chat_medico.png` (`177:4718`) & `emergency_chat.png` (`177:4791`):
/// - `medico`: Medifirst mascot avatar on left + solid Crimson `#9F0608` bubble + timestamp aligned bottom-left
/// - `responder`: Gray silhouette avatar on left + solid Crimson `#9F0608` bubble + timestamp aligned bottom-left
/// - `user`: Solid Medical Teal `#246F8A` bubble aligned right + circular user avatar on right + timestamp bottom-right
class MedifirstChatBubble extends StatelessWidget {
  const MedifirstChatBubble({
    super.key,
    required this.senderName,
    required this.message,
    required this.timeLabel,
    required this.role,
    this.sources = const <String>[],
    this.actionLabel,
    this.onActionTap,
  });

  final String senderName;
  final String message;
  final String timeLabel;
  final MedifirstChatSenderRole role;
  final List<String> sources;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final isUser = role == MedifirstChatSenderRole.user;
    final bubbleColor = isUser ? MedifirstColors.brandPrimary : MedifirstColors.brandCrimson;

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (!isUser) ...<Widget>[
            _buildAvatar(isUser: false),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  senderName,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: MedifirstColors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  constraints: const BoxConstraints(maxWidth: 270),
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                  decoration: BoxDecoration(
                    color: bubbleColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        message,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          height: 1.42,
                        ),
                      ),
                      if (sources.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 5,
                          runSpacing: 4,
                          children: sources
                              .map(
                                (s) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    s,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.8,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                      if (actionLabel != null && onActionTap != null) ...<Widget>[
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: onActionTap,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$actionLabel →',
                              style: TextStyle(
                                color: bubbleColor,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  timeLabel,
                  style: const TextStyle(fontSize: 10.5, color: MedifirstColors.textMuted),
                ),
              ],
            ),
          ),
          if (isUser) ...<Widget>[
            const SizedBox(width: 10),
            _buildAvatar(isUser: true),
          ],
        ],
      ),
    );
  }

  Widget _buildAvatar({required bool isUser}) {
    if (isUser) {
      return Container(
        width: 38,
        height: 38,
        decoration: const BoxDecoration(
          color: MedifirstColors.brandSoft,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.person_rounded, size: 22, color: MedifirstColors.brandPrimary),
      );
    }
    if (role == MedifirstChatSenderRole.medico) {
      return Container(
        width: 40,
        height: 40,
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: Image.asset('assets/medifirst_icon.png', fit: BoxFit.contain),
      );
    }
    return Container(
      width: 38,
      height: 38,
      decoration: const BoxDecoration(
        color: MedifirstColors.neutralInput,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.person_rounded, size: 24, color: Colors.white),
    );
  }
}

/// Reusable Figma Chat Input Composer Bar (`chat_medico.png` & `emergency_chat.png`):
/// Soft light-gray `#E5E5E5` rounded input container with subtle send action.
class MedifirstChatInputBar extends StatelessWidget {
  const MedifirstChatInputBar({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onSend,
    this.enabled = true,
    this.loading = false,
    this.inputKey,
    this.sendKey,
  });

  final TextEditingController controller;
  final String hintText;
  final VoidCallback onSend;
  final bool enabled;
  final bool loading;
  final Key? inputKey;
  final Key? sendKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Container(
        decoration: BoxDecoration(
          color: MedifirstColors.neutralPill,
          borderRadius: BorderRadius.circular(14),
        ),
        padding: const EdgeInsets.only(left: 14, right: 6),
        child: Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                key: inputKey,
                controller: controller,
                enabled: enabled && !loading,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) {
                  if (enabled && !loading) onSend();
                },
                decoration: InputDecoration(
                  hintText: hintText,
                  hintStyle: const TextStyle(fontSize: 13, color: MedifirstColors.textMuted),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            Material(
              color: enabled ? MedifirstColors.brandCrimson : MedifirstColors.borderStrong,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                key: sendKey,
                borderRadius: BorderRadius.circular(10),
                onTap: (enabled && !loading) ? onSend : null,
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: loading
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.send_rounded, color: Colors.white, size: 17),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
