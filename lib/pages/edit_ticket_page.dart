import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/ticket.dart';
import '../services/gemini_service.dart';

class EditTicketPage extends StatefulWidget {
  final Ticket ticket;

  const EditTicketPage({super.key, required this.ticket});

  @override
  State<EditTicketPage> createState() => _EditTicketPageState();
}

class _EditTicketPageState extends State<EditTicketPage> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  final _supabase = Supabase.instance.client;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.ticket.titulo);
    _descCtrl = TextEditingController(text: widget.ticket.descripcion);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _updateTicket() async {
    if (_loading) return;
    final title = _titleCtrl.text.trim();
    final description = _descCtrl.text.trim();

    if (title.isEmpty || description.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Escribe título y descripción antes de guardar el ticket.',
          ),
        ),
      );
      setState(() => _error = null);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final aiData = await GeminiService.analyzeTicket(
        title: title,
        description: description,
      );

      final updates = <String, dynamic>{
        'titulo': title,
        'descripcion': description,
      };

      if (aiData != null) {
        final categoria = (aiData['categoria'] as String?)?.toLowerCase();
        final prioridad = (aiData['prioridad'] as String?)?.toLowerCase();
        final respuestaDetallada = aiData['respuesta_detallada'];
        final respuestaCorta = aiData['respuesta_corta'];

        if (categoria != null) {
          updates['categoria_ai'] = categoria;
        }
        if (prioridad != null) {
          updates['prioridad_ai'] = prioridad;
        }
        if (respuestaDetallada != null) {
          updates['respuesta_sugerida_ai'] = respuestaDetallada;
        }
        if (respuestaCorta != null) {
          updates['respuesta_corta_ai'] = respuestaCorta;
        }
      }

      await _supabase
          .from('tickets')
          .update(updates)
          .eq('id', widget.ticket.id);

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on PostgrestException catch (e) {
      setState(() => _error = e.message);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      setState(() => _error = 'No se pudo actualizar el ticket.');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al actualizar el ticket. Intenta de nuevo.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editar ticket')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Título'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descCtrl,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Descripción'),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _updateTicket,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Guardar cambios'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
