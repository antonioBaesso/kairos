package br.com.baesso.kairos

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** O arquivo `resumo.json` é o mesmo que `resumo_test.dart` confere: os dois lados leem o mesmo formato. */
class ResumoTest {
    private val json = javaClass.getResource("/resumo.json")!!.readText()
    private val fimDoPrimeiro = 1798611300000L

    @Test
    fun `mostra o primeiro roteiro que nao terminou`() {
        val r = Resumo.ler(json, fimDoPrimeiro - 1)
        assertEquals(true, r.demonstracao)
        assertEquals("1", r.roteiro!!.id)
        assertEquals("Lugar a", r.roteiro!!.parada)
        assertEquals("2", Resumo.ler(json, fimDoPrimeiro).roteiro!!.id)
    }

    @Test
    fun `depois do ultimo, sobram os atalhos e o selo`() {
        val r = Resumo.ler(json, Long.MAX_VALUE)
        assertNull(r.roteiro)
        assertEquals(true, r.demonstracao)
    }

    @Test
    fun `dado ausente, estragado ou de outra versao vira os atalhos`() {
        val vazio = Resumo(demonstracao = false, roteiro = null)
        for (ruim in listOf(
            null,
            "",
            "{",
            "[]",
            "{}",
            json.replace("\"versao\":1", "\"versao\":2"),
            json.replace("\"titulo\"", "\"outro\""),
        )) {
            assertEquals(ruim, vazio, Resumo.ler(ruim, 0))
        }
    }
}
