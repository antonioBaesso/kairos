# Widget do iOS (T23, em aberto)

Este código **nunca foi compilado**: foi escrito sem Mac nem Xcode. Ele não está no `Runner.xcodeproj`, então o app de
iOS continua igual e sem widget até alguém seguir os passos abaixo.

## Ligar no Xcode

1. Abra `ios/Runner.xcworkspace`. Em *File > New > Target*, crie um *Widget Extension* chamado `WidgetKairos`, sem
   *Live Activity* e sem *Configuration Intent*, identificador `br.com.baesso.kairos.WidgetKairos`, iOS 15.
2. Troque os arquivos que o Xcode criar pelos desta pasta. Alvos de cada um:
   - `WidgetKairos.swift` e as duas `Localizable.strings`: só `WidgetKairos`;
   - `Resumo.swift`: `WidgetKairos` e `Runner`;
   - `PonteDoWidget.swift`: só `Runner`.
3. Nos *Build Settings* da extensão, aponte `INFOPLIST_FILE` e `CODE_SIGN_ENTITLEMENTS` para os arquivos desta pasta e
   iguale `MARKETING_VERSION` e `CURRENT_PROJECT_VERSION` aos do app.
4. Em *Signing & Capabilities*, escolha a equipe e ligue o App Group `group.br.com.baesso.kairos` nos **dois** alvos.
5. No `AppDelegate.swift`, depois do registro dos plugins:

   ```swift
   if let registro = engineBridge.pluginRegistry.registrar(forPlugin: "PonteDoWidget") {
     PonteDoWidget.unica.ligar(registro.messenger())
   }
   ```

6. No `SceneDelegate.swift`:

   ```swift
   override func scene(
     _ scene: UIScene, willConnectTo session: UISceneSession,
     options connectionOptions: UIScene.ConnectionOptions
   ) {
     PonteDoWidget.unica.receber(connectionOptions.urlContexts)
     super.scene(scene, willConnectTo: session, options: connectionOptions)
   }

   override func scene(_ scene: UIScene, openURLContexts contextos: Set<UIOpenURLContext>) {
     if !PonteDoWidget.unica.receber(contextos) {
       super.scene(scene, openURLContexts: contextos)
     }
   }
   ```

7. No `Info.plist` do app, ponha `FlutterDeepLinkingEnabled` como `false`: quem abre a tela é a ponte, não o Flutter.

## Conferir antes de fechar a T23

- [ ] `flutter build ios` passa com a extensão assinada.
- [ ] Sem roteiro, com roteiro, demonstração e app recém-instalado que nunca abriu.
- [ ] Os atalhos e o roteiro abrem a tela certa, com o app aberto e fechado.
- [ ] Apagar, reagendar e proibir +18 mudam o widget.
- [ ] Um roteiro termina com o app fechado, e o próximo aparece.
- [ ] Tema escuro, letra grande, VoiceOver, português e inglês.
- [ ] O widget não é oferecido na tela bloqueada.
