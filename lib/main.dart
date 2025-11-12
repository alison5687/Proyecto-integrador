import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Formulario Accesible',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        // Color primario y tema general: botones morados
        primarySwatch: Colors.purple,
        // Fondo de la aplicación: azul claro
        scaffoldBackgroundColor: Colors.lightBlue[50],
        // Estilos para botones comunes
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.purple,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(vertical: 15),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.purple,
            side: BorderSide(color: Colors.purple),
          ),
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: Colors.purple,
        ),
        iconTheme: IconThemeData(color: Colors.purple),
        checkboxTheme: CheckboxThemeData(
          fillColor: MaterialStateProperty.all(Colors.purple),
        ),
      ),
      home: AccessibleFormScreen(),
    );
  }
}

class AccessibleFormScreen extends StatefulWidget {
  @override
  _AccessibleFormScreenState createState() => _AccessibleFormScreenState();
}

class _AccessibleFormScreenState extends State<AccessibleFormScreen> {
  final FlutterTts flutterTts = FlutterTts();
  final _formKey = GlobalKey<FormState>();

  late stt.SpeechToText _speech;
  bool _isListening = false;
  Timer? _listenTimer;
  bool _hasAnnouncedComplete = false;
  bool _isReadingSummary = false;

  // Controladores de texto
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _telefonoController = TextEditingController();
  final TextEditingController _mensajeController = TextEditingController();

  String _selectedOption = 'Opción 1';
  bool _aceptoTerminos = false;

  @override
  void initState() {
    super.initState();
    _initTts();
    _speech = stt.SpeechToText();
    // Escuchar cambios en los controladores para detectar cuando el formulario queda completo
    _nombreController.addListener(_checkFormCompleteness);
    _emailController.addListener(_checkFormCompleteness);
    _telefonoController.addListener(_checkFormCompleteness);
    _mensajeController.addListener(_checkFormCompleteness);
  }

  Future<void> _initTts() async {
    await flutterTts.setLanguage("es-ES");
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.setVolume(1.0);
    // Handlers para controlar estado de reproducción y evitar repetición en bucle
    try {
      flutterTts.setStartHandler(() {
        if (mounted) setState(() => _isReadingSummary = true);
      });
    } catch (_) {}
    try {
      flutterTts.setCompletionHandler(() {
        if (mounted) setState(() => _isReadingSummary = false);
      });
    } catch (_) {}
    try {
      flutterTts.setCancelHandler(() {
        if (mounted) setState(() => _isReadingSummary = false);
      });
    } catch (_) {}
    try {
      flutterTts.setErrorHandler((message) {
        if (mounted) setState(() => _isReadingSummary = false);
      });
    } catch (_) {}
  }

  Future<void> _speak(String text) async {
    if (text.isNotEmpty) {
      await flutterTts.speak(text);
    }
  }

  void _readFieldDescription(String fieldName, String description) {
    _speak("Campo $fieldName. $description");
  }

  Future<void> _listenAndFill(TextEditingController controller, String fieldName) async {
    bool available = await _speech.initialize(
      onStatus: (status) => print('Estado del micrófono: $status'),
      onError: (error) => print('Error: $error'),
    );

    if (available) {
      
      setState(() => _isListening = true);

      _speech.listen(
        localeId: "es_ES",
        onResult: (result) {
            setState(() {
            String recognized = result.recognizedWords;
            // Si es el campo de correo, formatear palabras habladas a símbolos
            if (controller == _emailController) {
              recognized = _formatEmailFromSpeech(recognized);
            }
            controller.text = recognized;
            // Colocar el cursor al final
            controller.selection = TextSelection.collapsed(offset: controller.text.length);
          });
          // Comprobar si el formulario está completo tras actualizar el campo
          _checkFormCompleteness();
          if (result.finalResult) {
            // Si llegó resultado final, cancelar timer y detener escucha
            _listenTimer?.cancel();
            _speech.stop();
            setState(() => _isListening = false);
            _speak("Texto ingresado en el campo $fieldName");
          }
        },
      );


      _listenTimer?.cancel();
      _listenTimer = Timer(Duration(seconds: 8), () async {
        if (_isListening) {
          try {
            await _speech.stop();
          } catch (_) {}
          if (mounted) {
            setState(() => _isListening = false);
          }

        }
      });
    } else {
      _speak("No se pudo iniciar el reconocimiento de voz");
    }
  }

  void _submitForm() {

    // Si el formulario no está completo, avisar por voz sin pasos intermedios
    if (!_isFormComplete()) {
      final missing = _missingFields();
      String message;
      if (missing.isEmpty) {
        message = 'El formulario no está completo. Por favor complete todos los campos requeridos.';
      } else if (missing.length == 1) {
        message = 'Falta el campo: ${missing.first}.';
      } else {
        message = 'Faltan los siguientes campos: ${missing.join(', ')}.';
      }
      _speak(message);
      return;
    }

    // Validación tradicional y envío
    if (_formKey.currentState!.validate()) {
      if (!_aceptoTerminos) {
        _speak("Debe aceptar los términos y condiciones");
        return;
      }
      _speak("Formulario enviado correctamente. Gracias por registrarse");
    } else {
      _speak("Por favor, corrija los errores en el formulario");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('FORMULARIO ACCESIBLE'),
        actions: [
          IconButton(
            icon: Icon(Icons.volume_up),
            tooltip: 'Leer instrucciones',
            onPressed: () => _speak(
                "Formulario de registro. Complete todos los campos marcados como requeridos"),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Título principal
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Complete el formulario:',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.record_voice_over),
                    onPressed: () => _speak(
                        "Formulario de registro. Complete todos los campos marcados con asterisco"),
                  ),
                ],
              ),
              SizedBox(height: 20),

              // Campo Nombre
              _buildTextFieldWithSpeech(
                controller: _nombreController,
                label: 'Nombre completo *',
                hint: 'Ingrese su nombre',
                fieldName: 'Nombre completo',
                description: 'Requerido. Ingrese su nombre completo',
                validator: (value) => value == null || value.isEmpty
                    ? 'Por favor ingrese su nombre'
                    : null,
              ),
              SizedBox(height: 15),

              // Campo Email
              _buildTextFieldWithSpeech(
                controller: _emailController,
                label: 'Correo electrónico *',
                hint: 'ejemplo@correo.com',
                fieldName: 'Correo electrónico',
                description: 'Requerido. Ingrese un correo electrónico válido',
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor ingrese su correo';
                  }
                  if (!value.contains('@')) {
                    return 'Ingrese un correo válido';
                  }
                  return null;
                },
              ),
              SizedBox(height: 15),

              // Campo Teléfono
              _buildTextFieldWithSpeech(
                controller: _telefonoController,
                label: 'Teléfono',
                hint: '+57 300 123 4567',
                fieldName: 'Teléfono',
                description: 'Opcional. Ingrese su número de contacto',
                keyboardType: TextInputType.phone,
              ),
              SizedBox(height: 15),

              // Dropdown
              _buildDropdownWithSpeech(),
              SizedBox(height: 15),

              // Campo Mensaje
              _buildTextFieldWithSpeech(
                controller: _mensajeController,
                label: 'Mensaje o comentarios',
                hint: 'Escriba su mensaje aquí...',
                fieldName: 'Mensaje',
                description:
                    'Opcional. Escriba cualquier comentario adicional',
                maxLines: 4,
              ),
              SizedBox(height: 20),

              // Checkbox términos
              _buildCheckboxWithSpeech(),
              SizedBox(height: 30),

              // Botón Enviar
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: Icon(Icons.send),
                      label: Text('ENVIAR FORMULARIO'),
                      onPressed: _submitForm,
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  IconButton(
                    icon: Icon(Icons.volume_up),
                    onPressed: () => _speak(
                        "Botón enviar formulario. Presione para enviar la información"),
                  ),
                ],
              ),
              SizedBox(height: 20),

              // Botón Leer Resumen
              Center(
                child: OutlinedButton.icon(
                  icon: Icon(Icons.audio_file),
                  label: Text('LEER RESUMEN DEL FORMULARIO'),
                  onPressed: _readFormSummary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextFieldWithSpeech({
    required TextEditingController controller,
    required String label,
    required String hint,
    required String fieldName,
    required String description,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            IconButton(
              icon: Icon(Icons.help_outline, size: 18),
              tooltip: 'Leer descripción',
              onPressed: () =>
                  _readFieldDescription(fieldName, description),
            ),
            // Mic button with clear visual indicator when listening
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: CircleAvatar(
                    radius: 18,
                    backgroundColor: _isListening
                        ? Theme.of(context).primaryColor
                        : Colors.transparent,
                    child: Icon(
                      _isListening ? Icons.mic : Icons.mic_none,
                      color: _isListening ? Colors.white : Theme.of(context).primaryColor,
                    ),
                  ),
                  tooltip: 'Hablar para llenar el campo',
                  onPressed: () => _listenAndFill(controller, fieldName),
                ),
                if (_isListening)
                  Padding(
                    padding: EdgeInsets.only(left: 6.0),
                    child: Text(
                      'Escuchando...',
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        SizedBox(height: 5),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.all(12),
          ),
          onTap: () => _readFieldDescription(fieldName, description),
        ),
      ],
    );
  }

  //  Dropdown
  Widget _buildDropdownWithSpeech() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Tipo de consulta *',
                style: TextStyle(fontWeight: FontWeight.bold)),
            IconButton(
              icon: Icon(Icons.help_outline, size: 18),
              tooltip: 'Leer descripción',
              onPressed: () => _speak(
                  "Tipo de consulta. Seleccione una opción del menú desplegable"),
            ),
          ],
        ),
        SizedBox(height: 5),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _selectedOption,
                items: ['Opción 1', 'Opción 2', 'Opción 3', 'Opción 4']
                    .map((String value) => DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        ))
                    .toList(),
                onChanged: (newValue) {
                  setState(() {
                    _selectedOption = newValue!;
                  });
                  _speak("Seleccionado: $newValue");
                  _checkFormCompleteness();
                },
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.all(12),
                ),
              ),
            ),
            SizedBox(width: 8),
            // Botón para dictar la opción en lugar de elegirla manualmente
            IconButton(
              icon: CircleAvatar(
                radius: 18,
                backgroundColor:
                    _isListening ? Theme.of(context).primaryColor : Colors.transparent,
                child: Icon(
                  Icons.mic,
                  color: _isListening ? Colors.white : Theme.of(context).primaryColor,
                ),
              ),
              tooltip: 'Dictar opción',
              onPressed: () => _listenForOption(),
            ),
          ],
        ),
      ],
    );
  }

  //  Checkbox
  Widget _buildCheckboxWithSpeech() {
    return Row(
      children: [
        Checkbox(
          value: _aceptoTerminos,
      onChanged: (bool? value) {
        setState(() {
          _aceptoTerminos = value!;
        });
        _speak(value!
          ? "Términos aceptados"
          : "Términos no aceptados");
        _checkFormCompleteness();
        },
        ),
        Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _aceptoTerminos = !_aceptoTerminos;
              });
              _speak(_aceptoTerminos
                  ? "Términos aceptados"
                  : "Términos no aceptados");
              _checkFormCompleteness();
            },
            child: Text(
              'Acepto los términos y condiciones *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        IconButton(
          icon: Icon(Icons.help_outline, size: 18),
          tooltip: 'Leer descripción',
          onPressed: () => _speak(
              "Debe aceptar los términos y condiciones para continuar"),
        ),
      ],
    );
  }

  //  Leer resumen completo
  void _readFormSummary() {
    if (_isReadingSummary) {
      // Ya se está reproduciendo el resumen; ignorar pulsaciones adicionales
      return;
    }

    String summary = """
      Resumen del formulario:
      Nombre: ${_nombreController.text.isEmpty ? 'No ingresado' : _nombreController.text}.
      Email: ${_emailController.text.isEmpty ? 'No ingresado' : _emailController.text}.
      Teléfono: ${_telefonoController.text.isEmpty ? 'No ingresado' : _telefonoController.text}.
      Tipo de consulta: $_selectedOption.
      Mensaje: ${_mensajeController.text.isEmpty ? 'No ingresado' : _mensajeController.text}.
      Términos: ${_aceptoTerminos ? 'Aceptados' : 'No aceptados'}.
    """;
    _speak(summary);
  }

  @override
  void dispose() {
    // Remover listeners añadidos en initState
    _nombreController.removeListener(_checkFormCompleteness);
    _emailController.removeListener(_checkFormCompleteness);
    _telefonoController.removeListener(_checkFormCompleteness);
    _mensajeController.removeListener(_checkFormCompleteness);

    _nombreController.dispose();
    _emailController.dispose();
    _telefonoController.dispose();
    _mensajeController.dispose();
    flutterTts.stop();
    _listenTimer?.cancel();
    super.dispose();
  }

  bool _isFormComplete() {
    final nameOk = _nombreController.text.trim().isNotEmpty;
    final email = _emailController.text.trim();
    final emailOk = email.isNotEmpty && email.contains('@');
    final optionOk = _selectedOption.trim().isNotEmpty;
    final termsOk = _aceptoTerminos == true;
    return nameOk && emailOk && optionOk && termsOk;
  }

  void _checkFormCompleteness() {
    final complete = _isFormComplete();
    if (complete && !_hasAnnouncedComplete) {
      _hasAnnouncedComplete = true;
      _speak('Formulario completo, ya puede enviar el formulario');
    } else if (!complete && _hasAnnouncedComplete) {
      // Resetear bandera para permitir futuros anuncios
      _hasAnnouncedComplete = false;
    }
  }

  // Devuelve una lista con los nombres de los campos faltantes o inválidos
  List<String> _missingFields() {
    final missing = <String>[];
    if (_nombreController.text.trim().isEmpty) missing.add('Nombre');
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) missing.add('Correo electrónico');
    if (_selectedOption.trim().isEmpty) missing.add('Tipo de consulta');
    if (!_aceptoTerminos) missing.add('Aceptar términos y condiciones');
    return missing;
  }

  // Escuchar y seleccionar opción del dropdown por voz
  Future<void> _listenForOption() async {
    bool available = await _speech.initialize(
      onStatus: (status) => print('Estado del micrófono: $status'),
      onError: (error) => print('Error: $error'),
    );

    if (available) {
      // Iniciar la escucha inmediatamente (sin reproducir instrucción por TTS)
      setState(() => _isListening = true);

      _speech.listen(
        localeId: 'es_ES',
        onResult: (result) {
          final recognized = result.recognizedWords.toLowerCase();
          final matched = _matchOption(recognized);
          if (matched != null) {
            // Seleccionada por voz
            _listenTimer?.cancel();
            _speech.stop();
            setState(() {
              _selectedOption = matched;
              _isListening = false;
            });
            _speak('Seleccionado: $matched');
            _checkFormCompleteness();
          }
          if (result.finalResult && matched == null) {
            // Resultado final pero no se pudo mapear
            _speech.stop();
            setState(() => _isListening = false);
            _speak('No entendí la opción. Intente decir por ejemplo opción uno');
          }
        },
      );

      // Auto-stop a 4 segundos
      _listenTimer?.cancel();
      _listenTimer = Timer(Duration(seconds: 4), () async {
        if (_isListening) {
          try {
            await _speech.stop();
          } catch (_) {}
          if (mounted) setState(() => _isListening = false);
          _speak('El micrófono se detuvo automáticamente después de 4 segundos');
        }
      });
    } else {
      _speak('No se pudo iniciar el reconocimiento de voz');
    }
  }

  // Intentar mapear el texto reconocido a una de las opciones disponibles
  String? _matchOption(String recognized) {
    final options = ['Opción 1', 'Opción 2', 'Opción 3', 'Opción 4'];

    // Normalizar
    final r = recognized.replaceAll('ó', 'o');

    // Map de palabras a números
    final numberWords = {
      'uno': 1,
      '1': 1,
      'dos': 2,
      '2': 2,
      'tres': 3,
      '3': 3,
      'cuatro': 4,
      '4': 4,
      'primera': 1,
      'segunda': 2,
      'tercera': 3,
      'cuarta': 4,
      'opcion 1': 1,
      'opcion 2': 2,
      'opcion 3': 3,
      'opcion 4': 4,
    };

    // Buscar número explícito en la frase
    for (final entry in numberWords.entries) {
      if (r.contains(entry.key)) {
        final idx = entry.value - 1;
        if (idx >= 0 && idx < options.length) return options[idx];
      }
    }

    // Buscar coincidencia por texto completo (opcion uno, opcion 1, etc.)
    for (final opt in options) {
      final normalized = opt.toLowerCase().replaceAll('ó', 'o');
      if (r.contains(normalized) || normalized.contains(r)) return opt;
    }

    return null;
  }

  // Convierte frases habladas a una forma típica de correo electrónico.
  // Ejemplo: "juan punto perez arroba ejemplo punto com" -> "juan.perez@ejemplo.com"
  String _formatEmailFromSpeech(String text) {
    String s = text.toLowerCase().trim();

    // Reemplazos comunes en español e inglés
    final replacements = {
      r"\barroba\b": '@',
      r"\baroba\b": '@',
      r"\bat\b": '@',
      r"\bpunto\b": '.',
      r"\bdot\b": '.',
      r"\bcoma\b": ',',
      r"\bguion\b": '-',
      r"\bguión\b": '-',
      r"\bbarra\b": '/',
    };

    replacements.forEach((pattern, repl) {
      s = s.replaceAll(RegExp(pattern, caseSensitive: false), repl);
    });

    // Eliminar espacios alrededor de símbolos comunes (., @, -, /)
    s = s.replaceAllMapped(RegExp(r"\s*([@.\-_/,:])\s*"), (m) => m.group(1)!);

    // Además, quitar espacios redundantes
    s = s.replaceAll(RegExp(r"\s+"), ' ');

    return s;
  }
}