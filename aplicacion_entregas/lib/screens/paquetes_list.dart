import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ListPaquetesPage extends StatefulWidget {
  const ListPaquetesPage({super.key});

  @override
  State<ListPaquetesPage> createState() => _ListPaquetesPageState();
}

class _ListPaquetesPageState extends State<ListPaquetesPage> {
  List paquetes = [];
  bool loading = true;

  Future<void> cargarPaquetes() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");
    final agenteId = prefs.getInt("agente_id");

    final url = Uri.parse("http://localhost:8000/paquetes/$agenteId");

    final response = await http.get(
      url,
      headers: {"Authorization": "Bearer $token"},
    );

    if (response.statusCode == 200) {
      paquetes = jsonDecode(response.body);
    }

    setState(() => loading = false);
  }

  Future<void> cerrarSesion() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, "/login");
  }

  @override
  void initState() {
    super.initState();
    cargarPaquetes();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text("Paquetes Asignados"),
        elevation: 2,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: "Cerrar sesión",
            onPressed: cerrarSesion,
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : paquetes.isEmpty
              ? Center(
                  child: Text(
                    "No tienes paquetes asignados",
                    style: theme.textTheme.titleLarge,
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(15),
                  itemCount: paquetes.length,
                  itemBuilder: (context, i) {
                    final p = paquetes[i];

                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                      margin: const EdgeInsets.only(bottom: 15),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.background,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: theme.shadowColor.withOpacity(0.1),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          )
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(18),
                        leading: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.inventory_2_outlined,
                              color: theme.colorScheme.primary),
                        ),
                        title: Text(
                          "Paquete #${p['id']}",
                          style: theme.textTheme.titleMedium!.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              const Icon(Icons.location_on_outlined, size: 18),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  p['direccion_entrega'] ?? "Sin dirección",
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: Colors.white, // <- texto visible
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text("Detalles"),
                          onPressed: () {
                            Navigator.pushNamed(
                              context,
                              "/detalle",
                              arguments: p,
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
