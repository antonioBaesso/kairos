# A biblioteca do Firebase escreve no registro do aparelho o e-mail de quem
# entra. Na versão final, as mensagens de informação e depuração saem.
-assumenosideeffects class android.util.Log {
    public static int v(...);
    public static int d(...);
    public static int i(...);
}
