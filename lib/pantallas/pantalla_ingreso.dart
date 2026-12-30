import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../modelos/heroe.dart';
import '../tema/movil.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/vivo.dart';
import 'escucha_sala.dart';
import 'pantalla_seleccion.dart';

/// Pantalla 2. Nombre y correo, sin contraseña, o entrar como invitado.
class PantallaIngreso extends StatefulWidget {
  const PantallaIngreso({super.key});

  @override
  State<PantallaIngreso> createState() => _PantallaIngresoState();
}

class _PantallaIngresoState extends State<PantallaIngreso> {
  final _formulario = GlobalKey<FormState>();
  late final AppEstado _estado = AppScope.leer(context);
  late final _nombre = TextEditingController(text: _estado.nombre);
  late final _correo = TextEditingController(text: _estado.correo);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _estado.guia.decir(
        'Escribe tu nombre y tu correo, o toca el botón de arriba, Jugar como '
        'invitado.',
      );
    });
  }

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_formulario.currentState!.validate()) {
      _estado.guia.vibrar(3);
      _estado.guia.decir('Falta algo. Revisa tu nombre y tu correo.');
      return;
    }
    await _estado.entrar(_nombre.text, _correo.text);
    _continuar();
  }

  void _continuar() {
    if (!mounted) return;
    _estado.guia.vibrar(1);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: rutaSeleccion,
        builder: (_) => const PantallaSeleccion(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final apaisado = esApaisado(context);
    final lado = apaisado ? 56.0 : 96.0;
    return PantallaBase(
      titulo: '¿Quién juega?',
      anchoMaximo: 520,
      child: ListView(
        padding: apaisado
            ? const EdgeInsets.fromLTRB(20, 4, 20, 20)
            : const EdgeInsets.all(20),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SpriteVivo(Heroe.doki.sprite, lado: lado),
              const SizedBox(width: 12),
              SpriteVivo(Heroe.violeta.sprite, lado: lado, fase: .4),
            ],
          ),
          SizedBox(height: apaisado ? 8 : 20),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: Size(64, apaisado ? 64 : 84),
            ),
            onPressed: () {
              _estado.entrarComoInvitado();
              _continuar();
            },
            icon: const Icon(Icons.play_arrow, size: 34),
            label: const Text(
              'Jugar como invitado',
              style: TextStyle(fontSize: 21),
            ),
          ),
          SizedBox(height: apaisado ? 16 : 28),
          Text(
            'O entra con tu nombre',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: colores.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Form(
            key: _formulario,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nombre,
                  maxLength: 20,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nombre o apodo',
                    prefixIcon: Icon(Icons.face),
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Escribe un nombre o apodo'
                      : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _correo,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _entrar(),
                  decoration: const InputDecoration(
                    labelText: 'Correo',
                    helperText: 'Se guarda solo en este dispositivo',
                    prefixIcon: Icon(Icons.mail),
                  ),
                  validator: (v) =>
                      RegExp(r'^\S+@\S+\.\S+$').hasMatch((v ?? '').trim())
                      ? null
                      : 'Escribe un correo como ana@correo.com',
                ),
                const SizedBox(height: 16),
                OutlinedButton(onPressed: _entrar, child: const Text('Entrar')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
