import 'package:flutter/material.dart';

import '../medifirst_tokens.dart';

enum MedifirstChatSenderRole { medico, responder, user }

/// Reusable Chat Bubble replicating Figma `botBubble` / `nakesBubble` / `userBubble`:
/// - `medico`: Medifirst mascot avatar on left + deep Crimson (#9F0608) bubble
/// - `responder`: Nakes badge avatar on left + dark/crimson bubble
/// - `user`: Teal (#246F8A) bubble aligned right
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
    final bubbleColor = isUser
        ? MedifirstColors.brandPrimary
        : (role == MedifirstChatSenderRole.medico
            ? MedifirstColors.brandCrimson
            : MedifirstColors.darkSurface);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (!isUser) ...<Widget>[
            Container(
              width: 36,
              height: 36,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: MedifirstColors.brandSoft,
                shape: BoxShape.circle,
                border: Border.all(color: MedifirstColors.brandSoftBorder),
              ),
              child: role == MedifirstChatSenderRole.medico
                  ? Image.asset('assets/medifirst_icon.png', fit: BoxFit.contain)
                  : const Icon(Icons.medical_services_rounded, size: 18, color: MedifirstColors.brandCrimson),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  senderName,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: MedifirstColors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: bubbleColor,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 16),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        message,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.8,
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
                const SizedBox(height: 3),
                Text(
                  timeLabel,
                  style: const TextStyle(fontSize: 10, color: MedifirstColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable Chat Input Composer bar matching Figma's rounded neutral input field.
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
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: MedifirstColors.borderDefault)),
      ),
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
                filled: true,
                fillColor: MedifirstColors.neutralCard,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: enabled ? MedifirstColors.brandCrimson : MedifirstColors.borderStrong,
            shape: const CircleBorder(),
            child: InkWell(
              key: sendKey,
              customBorder: const CircleBorder(),
              onTap: (enabled && !loading) ? onSend : null,
              child: Padding(
                padding: const EdgeInsets.all(11),
                child: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.send_rounded, color: Colors.white, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
