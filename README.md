# Music DL

App Flutter per ascoltare offline la musica scaricata da YouTube: libreria, playlist, player.
Gira su Windows (banco di prova), Android e iPhone.

L'app sta in `src/client/`: `flutter run`, `flutter test` e `flutter analyze` si lanciano da lì.
Ogni area ha un `AREA.md` con i suoi controlli; `python check.py` li esegue tutti.

## IPA per iPhone

La build iOS si fa su un runner macOS di GitHub; non serve un Mac.

```
gh workflow run ios.yml
gh run watch                                  # attende la fine
gh run download --name Music-iOS-unsigned     # scarica Music-unsigned.ipa
```

L'IPA **non è firmato**: va installato con AltStore o Sideloadly, che lo firmano con il tuo
Apple ID. Con un Apple ID gratuito la firma dura 7 giorni e va rinnovata (AltStore e Sideloadly
lo fanno in automatico se il PC resta acceso sulla stessa rete); con l'Apple Developer Program
dura circa un anno.
