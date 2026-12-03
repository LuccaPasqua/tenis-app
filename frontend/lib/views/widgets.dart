import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/models/player.dart';

class AppColors {
  static const match = Color.fromARGB(255, 20, 46, 176);
  static const event = Color.fromARGB(255, 218, 91, 22);
  static const player = Color.fromARGB(255, 6, 160, 3);
}

String formatDate(DateTime date) {
  final local = date.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
}

class PageHeader extends StatelessWidget {
  final String title;
  final Color color;

  const PageHeader({super.key, required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color),
        ),
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

class EmptyView extends StatelessWidget {
  final String message;

  const EmptyView(this.message, {super.key});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
}

class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorView({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 40),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: onRetry, child: const Text('Tentar novamente')),
          ],
        ),
      ),
    );
  }
}

// Ícone mostrado nos registros que ainda não foram enviados para a API.
class PendingIcon extends StatelessWidget {
  final bool isPending;

  const PendingIcon({super.key, required this.isPending});

  @override
  Widget build(BuildContext context) {
    if (!isPending) return const SizedBox.shrink();
    return const Tooltip(
      message: 'Aguardando sincronização',
      child: Icon(Icons.cloud_upload_outlined, size: 18, color: Colors.grey),
    );
  }
}

class PlayerAvatar extends StatelessWidget {
  final Player player;
  final double radius;

  const PlayerAvatar({super.key, required this.player, this.radius = 22});

  @override
  Widget build(BuildContext context) {
    final ImageProvider? image = player.localImage != null
        ? FileImage(File(player.localImage!))
        : (player.imgUrl != null && player.imgUrl!.isNotEmpty)
            ? NetworkImage(player.imgUrl!)
            : null;

    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.grey.shade300,
      backgroundImage: image,
      onBackgroundImageError: image != null ? (_, _) {} : null,
      child: image == null ? Icon(Icons.person, size: radius) : null,
    );
  }
}

Future<bool> confirmDelete(BuildContext context, String message) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Confirmar exclusão'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Excluir', style: TextStyle(color: Colors.red)),
        ),
      ],
    ),
  );
  return result ?? false;
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
