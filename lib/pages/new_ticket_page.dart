import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/gemini_service.dart';

class NewTicketPage extends StatefulWidget {
  const NewTicketPage({super.key});

  @override
  State<NewTicketPage> createState() => _NewTicketPageState();
}

class _NewTicketPageState extends State<NewTicketPage> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _supabase = Supabase.instance.client;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _createTicket() async {
    if (_loading) return;
    final title = _titleCtrl.text.trim();
    final description = _descCtrl.text.trim();
    if (title.isEmpty || description.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Escribe título y descripción antes de crear el ticket.',
          ),
        ),
      );
      setState(() => _error = null);
      return;
    }

    final user = _supabase.auth.currentUser;
    if (user == null) {
      setState(() => _error = 'Debes iniciar sesión nuevamente.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final inserted = await _supabase
          .from('tickets')
          .insert({
            'user_id': user.id,
            'titulo': title,
            'descripcion': description,
            'estado': 'pendiente',
          })
          .select()
          .single();

      final ticketId = inserted['id'] as String;
      final aiData = await GeminiService.analyzeTicket(
        title: title,
        description: description,
      );

      if (aiData != null) {
        final categoria = (aiData['categoria'] as String?)?.toLowerCase();
        final prioridad = (aiData['prioridad'] as String?)?.toLowerCase();
        final respuestaDetallada =
            aiData['respuesta_detallada'] ?? aiData['respuesta'];
        final respuestaCorta =
            aiData['respuesta_corta'] ??
            aiData['respuesta'] ??
            respuestaDetallada;

        await _supabase
            .from('tickets')
            .update({
              'categoria_ai': categoria,
              'prioridad_ai': prioridad,
              'respuesta_sugerida_ai': respuestaDetallada,
              'respuesta_corta_ai': respuestaCorta,
            })
            .eq('id', ticketId);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('IA no procesó este ticket.')),
          );
        }
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on PostgrestException catch (e) {
      setState(() => _error = e.message);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (e) {
      setState(() => _error = 'No se pudo crear el ticket.');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al crear el ticket. Intenta de nuevo.'),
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
      appBar: AppBar(title: const Text('Nuevo ticket')),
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
                onPressed: _loading ? null : _createTicket,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Crear ticket'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
