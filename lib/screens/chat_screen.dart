import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/chat_provider.dart';
import '../providers/model_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/constants.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/session_list_tile.dart';
import 'about_screen.dart';
import 'model_selection_screen.dart';
import 'theme_settings_screen.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatProvider);
    final chatNotifier = ref.read(chatProvider.notifier);
    final themeState = ref.watch(themeProvider);
    final modelState = ref.watch(modelManagerProvider);
    final modelNotifier = ref.read(modelManagerProvider.notifier);

    if (chatState.showDisclaimer) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _showDisclaimerDialog(chatNotifier);
      });
    }

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            tooltip: 'Toggle theme',
            onPressed: () => ref.read(themeProvider.notifier).toggleTheme(),
            icon: Icon(themeState.isDark ? Icons.light_mode : Icons.dark_mode),
          ),
          IconButton(
            tooltip: 'Switch model',
            onPressed: () {
              showModalBottomSheet<void>(
                context: context,
                builder: (_) => _ModelSwitcherSheet(
                  modelState: modelState,
                  onSelect: (id) async {
                    await modelNotifier.setActiveModel(id);
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              );
            },
            icon: const Icon(Icons.swap_horiz),
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.add_comment_outlined),
                title: const Text('New Chat'),
                onTap: () async {
                  Navigator.pop(context);
                  await chatNotifier.newChat();
                },
              ),
              ListTile(
                leading: const Icon(Icons.memory),
                title: const Text('Manage Models'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ModelSelectionScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('About'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
                  );
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('Theme Colors'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ThemeSettingsScreen(),
                    ),
                  );
                },
              ),
              const Divider(),
              Expanded(
                child: ListView.builder(
                  itemCount: chatState.sessions.length,
                  itemBuilder: (context, index) {
                    final session = chatState.sessions[index];
                    return Dismissible(
                      key: ValueKey(session.id),
                      direction: DismissDirection.endToStart,
                      confirmDismiss: (_) => _confirmDelete(context),
                      onDismissed: (_) => chatNotifier.deleteSession(session.id),
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 18),
                        color: Colors.redAccent,
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      child: SessionListTile(
                        session: session,
                        isActive: session.id == chatState.activeSessionId,
                        onTap: () async {
                          Navigator.pop(context);
                          await chatNotifier.selectSession(session.id);
                        },
                        onDelete: () async {
                          final ok = await _confirmDelete(context);
                          if (ok) {
                            await chatNotifier.deleteSession(session.id);
                          }
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          if (chatState.isModelLoading) const LinearProgressIndicator(),
          if (chatState.error != null)
            MaterialBanner(
              content: Text(chatState.error!),
              actions: [
                TextButton(
                  onPressed: () => chatNotifier.stopGenerating(),
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          Expanded(
            child: ListView.builder(
              reverse: true,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(12),
              itemCount: chatState.messages.length + (chatState.isGenerating ? 1 : 0),
              itemBuilder: (context, index) {
                if (chatState.isGenerating && index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'EarlAI is typing...',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  );
                }
                final offset = chatState.isGenerating ? 1 : 0;
                final message = chatState.messages[
                    chatState.messages.length - 1 - (index - offset)];
                return ChatBubble(message: message);
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: AnimatedPadding(
          duration: const Duration(milliseconds: 150),
          padding: EdgeInsets.only(
            left: 12,
            right: 12,
            bottom: MediaQuery.of(context).viewInsets.bottom + 12,
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(chatNotifier),
                  decoration: const InputDecoration(
                    hintText: 'Type a message...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              chatState.isGenerating
                  ? OutlinedButton(
                      onPressed: chatNotifier.stopGenerating,
                      child: const Text('Stop'),
                    )
                  : FilledButton(
                      onPressed: () => _send(chatNotifier),
                      child: const Icon(Icons.send),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _send(ChatNotifier chatNotifier) async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    await chatNotifier.sendMessage(text);
  }

  Future<void> _showDisclaimerDialog(ChatNotifier chatNotifier) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Privacy Notice'),
          content: const Text('Your conversations are stored only on this device.'),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Understood'),
            ),
          ],
        );
      },
    );
    await chatNotifier.acknowledgeDisclaimer();
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete chat session?'),
          content: const Text('This chat history will be removed from this device.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
          ],
        );
      },
    );
    return result ?? false;
  }
}

class _ModelSwitcherSheet extends StatelessWidget {
  const _ModelSwitcherSheet({
    required this.modelState,
    required this.onSelect,
  });

  final ModelManagerState modelState;
  final Future<void> Function(String modelId) onSelect;

  @override
  Widget build(BuildContext context) {
    final downloaded = modelState.downloadedModels;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Switch Model', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            if (downloaded.isEmpty)
              const Text('No downloaded models yet.')
            else
              ...downloaded.map((model) {
                final selected = model.id == modelState.activeModelId;
                return ListTile(
                  title: Text(model.name),
                  subtitle: Text('${model.quantization} - ${model.prettySizeGb}'),
                  trailing: selected ? const Icon(Icons.check_circle) : null,
                  onTap: () => onSelect(model.id),
                );
              }),
          ],
        ),
      ),
    );
  }
}

