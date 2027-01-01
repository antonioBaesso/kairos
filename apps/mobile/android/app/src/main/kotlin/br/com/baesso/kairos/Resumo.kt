package br.com.baesso.kairos

import org.json.JSONException
import org.json.JSONObject

/** O que o widget mostra. Escrito por `resumo.dart`. */
data class Resumo(val demonstracao: Boolean, val roteiro: Roteiro?) {
    data class Roteiro(
        val id: String,
        val titulo: String,
        val quando: String,
        val parada: String,
    )

    companion object {
        const val VERSAO = 1

        /** O primeiro roteiro que não terminou até [agora]. Dado estragado ou de outra versão vira o
         * estado sem roteiro. */
        fun ler(json: String?, agora: Long): Resumo {
            val vazio = Resumo(demonstracao = false, roteiro = null)
            if (json == null) return vazio
            return try {
                val raiz = JSONObject(json)
                if (raiz.getInt("versao") != VERSAO) return vazio
                val roteiros = raiz.getJSONArray("roteiros")
                val atual = (0 until roteiros.length())
                    .map(roteiros::getJSONObject)
                    .firstOrNull { it.getLong("fim") > agora }
                Resumo(
                    raiz.getBoolean("demonstracao"),
                    atual?.let {
                        Roteiro(
                            it.getString("id"),
                            it.getString("titulo"),
                            it.getString("quando"),
                            it.getString("parada"),
                        )
                    },
                )
            } catch (_: JSONException) {
                vazio
            }
        }
    }
}
