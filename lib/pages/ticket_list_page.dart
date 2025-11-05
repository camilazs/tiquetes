import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/ticket.dart';
import '../widgets/info_chip.dart';
import 'new_ticket_page.dart';
import 'ticket_detail_page.dart';

class TicketListPage extends StatefulWidget {
  const TicketListPage({super.key});

  @override
  State<TicketListPage> createState() => _TicketListPageState();
}

class _TicketListPageState extends State<TicketListPage> {
  final _supabase = Supabase.instance.client;

  static const Map<String, String?> _categoryFilters = {
    'Todos': null,
    'Plataforma': 'plataforma',
    'Académico': 'académico',
    'Infraestructura': 'infraestructura',
    'Pagos': 'pagos',
    'Otro': 'otro',
  };

  String _selectedFilter = _categoryFilters.keys.first;
  int _refreshKey = 0;

  Stream<List<Map<String, dynamic>>> _ticketStream(String userId) {
    return _supabase
        .from('tickets')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false);
  }

  @override
  Widget build(BuildContext context) {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final stream = _ticketStream(user.id);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0.5,
        title: const Text('Mis tickets'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _supabase.auth.signOut(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: InputDecorator(
              isEmpty: false,
              decoration: const InputDecoration(
                labelText: 'Filtrar por categoría',
                border: OutlineInputBorder(),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedFilter,
                  isExpanded: true,
                  items: _categoryFilters.keys
                      .map(
                        (label) => DropdownMenuItem<String>(
                          value: label,
                          child: Text(label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null || value == _selectedFilter) return;
                    setState(() => _selectedFilter = value);
                  },
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              key: ValueKey('$_selectedFilter-$_refreshKey'),
              stream: stream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                final records = snapshot.data ?? [];
                if (records.isEmpty) {
                  return const Center(child: Text('No hay tickets'));
                }

                final tickets = _applyCategoryFilter(
                  records.map(Ticket.fromMap).toList(),
                );

                if (tickets.isEmpty) {
                  return const Center(
                    child: Text('No hay tickets para esta categoría'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: tickets.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final ticket = tickets[index];
                    final firstLine = _firstLine(ticket.descripcion);
                    final categoryLabel = _formatLabel(
                      ticket.categoriaAi,
                      fallback: 'Sin IA',
                    );
                    final priorityLabel = _formatLabel(
                      ticket.prioridadAi,
                      fallback: 'Sin prioridad',
                    );
                    final estadoLabel = _formatLabel(
                      ticket.estado,
                      fallback: 'pendiente',
                    );
                    final resumen = ticket.respuestaCortaAi;
                    final priorityColor = _priorityColor(ticket.prioridadAi);
                    final priorityLabelColor = _priorityLabelColor(
                      priorityColor,
                    );

                    return InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () async {
                        final refresh = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => TicketDetailPage(ticket: ticket),
                          ),
                        );
                        if (refresh == true && mounted) {
                          setState(() => _refreshKey++);
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Colors.white, Color(0xFFF6F7FF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    ticket.titulo,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF1E1B4B),
                                        ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                InfoChip(
                                  label: estadoLabel.toUpperCase(),
                                  color: Colors.blueGrey.shade50,
                                  textColor: Colors.blueGrey.shade700,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                ),
                              ],
                            ),
                            if (firstLine.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                firstLine,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: Colors.black87),
                              ),
                            ],
                            if ((resumen ?? '').isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF2FF),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  resumen!,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: const Color(0xFF312E81),
                                        height: 1.4,
                                      ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                InfoChip(
                                  label: categoryLabel,
                                  color: Colors.indigo.shade50,
                                  textColor: Colors.indigo.shade800,
                                ),
                                InfoChip(
                                  label: priorityLabel,
                                  color: priorityColor,
                                  textColor: priorityLabelColor,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewTicket,
        label: const Text('Nuevo ticket'),
        icon: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _openNewTicket() async {
    final created = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const NewTicketPage()));
    if (created == true && mounted) {
      setState(() => _refreshKey++);
    }
  }

  List<Ticket> _applyCategoryFilter(List<Ticket> tickets) {
    final categoryValue = _categoryFilters[_selectedFilter];
    if (categoryValue == null) {
      return tickets;
    }
    return tickets
        .where((ticket) => ticket.categoriaAi == categoryValue)
        .toList();
  }

  String _firstLine(String text) {
    final line = text.split('\n').first.trim();
    return line;
  }

  String _formatLabel(String? value, {required String fallback}) {
    if (value == null || value.isEmpty) return fallback;
    if (value.length == 1) {
      return value.toUpperCase();
    }
    return value[0].toUpperCase() + value.substring(1);
  }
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
