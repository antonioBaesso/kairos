package br.com.baesso.kairos

import android.content.Intent
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Liga o widget da tela inicial ao app. O outro lado é `tela_inicial_do_sistema.dart`. */
class MainActivity : FlutterActivity() {
    private var canal: MethodChannel? = null
    private var abertura: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Voltar pelos recentes repete o intent antigo: não é um toque novo
        val repetido = savedInstanceState != null ||
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (!repetido) abertura = intent.getStringExtra(CAMINHO)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        canal = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kairos/widget").apply {
            setMethodCallHandler { chamada, resposta ->
                when (chamada.method) {
                    "mostrar" -> {
                        WidgetKairos.guardar(this@MainActivity, chamada.arguments as String)
                        resposta.success(null)
                    }
                    "abertura" -> {
                        resposta.success(abertura)
                        abertura = null
                    }
                    else -> resposta.notImplemented()
                }
            }
        }
        // O outro lado é `tela_sem_captura.dart`
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kairos/tela")
            .setMethodCallHandler { chamada, resposta ->
                if (chamada.method == "semCaptura") {
                    if (chamada.arguments == true) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }
                    resposta.success(null)
                } else {
                    resposta.notImplemented()
                }
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        intent.getStringExtra(CAMINHO)?.let { canal?.invokeMethod("abrir", it) }
    }

    companion object {
        const val CAMINHO = "caminho"
    }
}
