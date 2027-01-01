package br.com.baesso.kairos

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews

/** O próximo roteiro na tela inicial ou, sem nenhum, dois atalhos. Só lê o que o app guardou: não usa
 * rede, localização nem acorda o app. */
class WidgetKairos : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        manager.updateAppWidget(ids, desenhar(context))
    }

    companion object {
        private const val RESUMO = "resumo"

        private fun dados(context: Context) =
            context.getSharedPreferences("widget", Context.MODE_PRIVATE)

        fun guardar(context: Context, resumo: String) {
            dados(context).edit().putString(RESUMO, resumo).apply()
            AppWidgetManager.getInstance(context)
                ?.updateAppWidget(ComponentName(context, WidgetKairos::class.java), desenhar(context))
        }

        private fun desenhar(context: Context): RemoteViews {
            val resumo = Resumo.ler(
                dados(context).getString(RESUMO, null),
                System.currentTimeMillis(),
            )
            val roteiro = resumo.roteiro
            val selo = if (resumo.demonstracao) View.VISIBLE else View.GONE
            val demonstracao = context.getString(R.string.widget_demonstracao)
            if (roteiro == null) {
                return RemoteViews(context.packageName, R.layout.widget_atalhos).apply {
                    setViewVisibility(R.id.selo, selo)
                    setTextViewText(R.id.selo, demonstracao)
                    setTextViewText(R.id.mapa, context.getString(R.string.widget_mapa))
                    setTextViewText(R.id.favoritos, context.getString(R.string.widget_favoritos))
                    setOnClickPendingIntent(R.id.mapa, abrir(context, "/"))
                    setOnClickPendingIntent(R.id.favoritos, abrir(context, "/favoritos"))
                }
            }
            val parada = context.getString(R.string.widget_parada, roteiro.parada)
            return RemoteViews(context.packageName, R.layout.widget_roteiro).apply {
                setViewVisibility(R.id.selo, selo)
                setTextViewText(R.id.selo, demonstracao)
                setTextViewText(R.id.titulo, roteiro.titulo)
                setTextViewText(R.id.quando, roteiro.quando)
                setTextViewText(R.id.parada, parada)
                // Inteiro para o leitor de tela, mesmo que a letra grande corte algo
                setContentDescription(
                    R.id.roteiro,
                    listOfNotNull(
                        demonstracao.takeIf { resumo.demonstracao },
                        roteiro.titulo,
                        roteiro.quando,
                        parada,
                    ).joinToString(". "),
                )
                setOnClickPendingIntent(R.id.roteiro, abrir(context, "/roteiros/${roteiro.id}"))
            }
        }

        private fun abrir(context: Context, caminho: String): PendingIntent =
            PendingIntent.getActivity(
                context,
                // Um por destino: com o mesmo número, um trocaria o endereço do outro
                when (caminho) {
                    "/" -> 0
                    "/favoritos" -> 1
                    else -> 2
                },
                Intent(context, MainActivity::class.java)
                    // Com outro app aberto por cima do Kairos, sem isto haveria dois Kairos
                    .addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP,
                    )
                    .putExtra(MainActivity.CAMINHO, caminho),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
    }
}
