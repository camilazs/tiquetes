import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/ticket.dart';
import '../widgets/info_chip.dart';
import 'edit_ticket_page.dart';

class TicketDetailPage extends StatefulWidget {
  final Ticket ticket;

  const TicketDetailPage({super.key, required this.ticket});

  @override
  State<TicketDetailPage> createState() => _TicketDetailPageState();
}

class _TicketDetailPageState extends State<TicketDetailPage> {
  late Ticket _ticket;
  bool _updated = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _ticket = widget.ticket;
  }

  @override
  Widget build(BuildContext context) {
    final priorityColor = _priorityColor(_ticket.prioridadAi);
    final priorityLabelColor = _priorityLabelColor(priorityColor);
    final descriptionTitleStyle = Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.of(context).pop(_updated);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F4F6),
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(_updated),
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
          ),
          title: Text(_ticket.titulo),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0.5,
          actions: [
            IconButton(
              tooltip: 'Editar ticket',
              onPressed: _deleting ? null : _editTicket,
              icon: const Icon(Icons.edit_note_outlined),
            ),
            IconButton(
              tooltip: 'Eliminar ticket',
              onPressed: _deleting ? null : _confirmDelete,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    InfoChip(
                      label:
                          'Categoría: ${_formatLabel(_ticket.categoriaAi, fallback: '---')}',
                      color: Colors.indigo.shade50,
                      textColor: Colors.indigo.shade800,
                    ),
                    InfoChip(
                      label:
                          'Prioridad: ${_formatLabel(_ticket.prioridadAi, fallback: '---')}',
                      color: priorityColor,
                      textColor: priorityLabelColor,
                    ),
                    InfoChip(
                      label:
                          'Estado: ${_formatLabel(_ticket.estado, fallback: 'Pendiente')}',
                      color: Colors.blueGrey.shade50,
                      textColor: Colors.blueGrey.shade700,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Descripción', style: descriptionTitleStyle),
                const SizedBox(height: 6),
                Text(_ticket.descripcion),
                if ((_ticket.respuestaCortaAi ?? '').isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text('Resumen IA', style: descriptionTitleStyle),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _ticket.respuestaCortaAi ?? '---',
                      style: const TextStyle(height: 1.4),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Text('Respuesta sugerida', style: descriptionTitleStyle),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _ticket.respuestaSugeridaAi ?? '---',
                    style: const TextStyle(height: 1.4),
                  ),
                ),
                const SizedBox(height: 24),
                if (_deleting)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: CircularProgressIndicator(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editTicket() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EditTicketPage(ticket: _ticket)),
    );

    if (result == true) {
      await _reloadTicket();
      setState(() {
        _updated = true;
      });
    }
  }

  Future<void> _reloadTicket() async {
    final updated = await Supabase.instance.client
        .from('tickets')
        .select()
        .eq('id', _ticket.id)
        .single();

    setState(() {
      _ticket = Ticket.fromMap(updated);
    });
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Eliminar ticket'),
          content: const Text(
            'Esta acción no se puede deshacer. ¿Seguro que deseas eliminar este ticket?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    setState(() => _deleting = true);

    try {
      await Supabase.instance.client
          .from('tickets')
          .delete()
          .eq('id', _ticket.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on PostgrestException catch (e) {
      setState(() => _deleting = false);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      setState(() => _deleting = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo eliminar el ticket. Inténtalo otra vez.'),
        ),
      );
    }
  }
}

String _formatLabel(String? value, {required String fallback}) {
  if (value == null || value.isEmpty) {
    return fallback;
  }
  if (value.length == 1) {
    return value.toUpperCase();
  }
  return value[0].toUpperCase() + value.substring(1);
}

Color _priorityColor(String? priority) {
  switch (priority?.toLowerCase()) {
    case 'alta':
      return Colors.redAccent;
    case 'media':
      return Colors.orangeAccent;
    case 'baja':
      return Colors.green;
    default:
      return Colors.grey;
  }
}

Color _priorityLabelColor(Color background) {
  return background.computeLuminance() > 0.5 ? Colors.black : Colors.white;
}
