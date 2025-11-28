import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class DetallePaquetePage extends StatefulWidget {
  final Map paquete;

  const DetallePaquetePage({super.key, required this.paquete});

  @override
  State<DetallePaquetePage> createState() => _DetallePaquetePageState();
}

class _DetallePaquetePageState extends State<DetallePaquetePage> {
  File? imagenFile;
  Uint8List? imagenBytes;
  Position? posicion;
  bool sending = false;

  bool get yaEntregado => widget.paquete["estado"] == "entregado";

  // ======================
  // TOMAR FOTO
  // ======================
  Future<void> tomarFoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );

    if (picked != null) {
      if (kIsWeb) {
        imagenBytes = await picked.readAsBytes();
      } else {
        imagenFile = File(picked.path);
      }
      setState(() {});
    }
  }

  // ======================
  // GPS
  // ======================
  Future<void> obtenerGPS() async {
    LocationPermission permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      await Geolocator.requestPermission();
    }

    posicion = await Geolocator.getCurrentPosition();
    setState(() {});
  }

  // ======================
  // ENVIAR ENTREGA
  // ======================
  Future<void> entregar() async {
    if ((imagenFile == null && imagenBytes == null) || posicion == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Falta foto o ubicación")),
      );
      return;
    }

    setState(() => sending = true);

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");
    final agenteId = prefs.getInt("agente_id");

    final url = Uri.parse("http://localhost:8000/paquetes/entregar");

    final request = http.MultipartRequest("POST", url);
    request.headers["Authorization"] = "Bearer $token";

    request.fields["paquete_id"] = widget.paquete['id'].toString();
    request.fields["agente_id"] = agenteId.toString();
    request.fields["lat"] = posicion!.latitude.toString();
    request.fields["lng"] = posicion!.longitude.toString();
    request.fields["notas"] = "";

    if (kIsWeb) {
      request.files.add(
        http.MultipartFile.fromBytes(
          "foto",
          imagenBytes!,
          filename: "foto_web.jpg",
        ),
      );
    } else {
      request.files.add(
        await http.MultipartFile.fromPath(
          "foto",
          imagenFile!.path,
        ),
      );
    }

    final resp = await request.send();
    setState(() => sending = false);

    if (resp.statusCode == 200) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error al entregar: ${resp.statusCode}")),
      );
    }
  }

  // ======================
  // MOSTRAR IMAGEN
  // ======================
  Widget mostrarImagen() {
    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade300),
        color: Colors.grey.shade100,
      ),
      clipBehavior: Clip.hardEdge,
      child: kIsWeb
          ? (imagenBytes != null
              ? Image.memory(imagenBytes!, fit: BoxFit.cover)
              : const Center(child: Text("No hay imagen")))
          : (imagenFile != null
              ? Image.file(imagenFile!, fit: BoxFit.cover)
              : const Center(child: Text("No hay imagen"))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.paquete;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text("Paquete #${p['id']}"),
        centerTitle: true,
        actions: [
          if (yaEntregado)
            Icon(Icons.check_circle, color: Colors.greenAccent, size: 28),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Tarjeta de información
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Dirección",
                      style: theme.textTheme.labelLarge,
                    ),
                    Text(
                      p['direccion_entrega'],
                      style: theme.textTheme.titleMedium!
                          .copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "Descripción",
                      style: theme.textTheme.labelLarge,
                    ),
                    Text(
                      p['descripcion'],
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          "Estado: ",
                          style: theme.textTheme.labelLarge,
                        ),
                        Text(
                          p['estado'],
                          style: theme.textTheme.bodyMedium!.copyWith(
                            fontWeight: FontWeight.bold,
                            color: yaEntregado ? Colors.green : Colors.orange,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 25),

            if (yaEntregado)
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.check_circle, color: Colors.green),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "✔ Este paquete ya fue entregado",
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),

            if (!yaEntregado) ...[
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: tomarFoto,
                icon: const Icon(Icons.camera_alt),
                label: const Text("Tomar / Subir Foto"),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                ),
              ),
              const SizedBox(height: 15),
              mostrarImagen(),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: obtenerGPS,
                icon: const Icon(Icons.gps_fixed),
                label: const Text("Obtener Ubicación"),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                  backgroundColor: Colors.blueAccent,
                ),
              ),
              if (posicion != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    "Lat: ${posicion!.latitude} - Lng: ${posicion!.longitude}",
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              const SizedBox(height: 30),
              sending
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton.icon(
                      onPressed: entregar,
                      icon: const Icon(Icons.check),
                      label: const Text(
                        "Paquete entregado",
                        style: TextStyle(fontSize: 18),
                      ),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 55),
                        backgroundColor: Colors.green,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
            ],
          ],
        ),
      ),
    );
  }
}
