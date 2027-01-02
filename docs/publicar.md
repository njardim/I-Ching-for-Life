# Publicar uma versão nova

Guia para o Nuno. A primeira parte repete-se em cada versão; as outras fazem-se uma só vez. O que
escrever em cada campo das lojas está em [respostas-das-lojas.md](respostas-das-lojas.md).

## Em cada versão

1. **Mude o número da versão** em dois ficheiros, no site do GitHub (lápis no canto do ficheiro) ou
   pedindo ao Claude:
   - `app/pubspec.yaml`, na linha `version: 1.0.0+11`. A primeira parte é o que as pessoas veem. O
     número depois do `+` tem de subir sempre, mesmo numa correção pequena.
   - `app/lib/screens/pages.dart`, na linha `appVersion = '1.0.0'`, só com a primeira parte.
2. **Integre no main** e espere que todas as verificações do pull request fiquem verdes. Se os dois
   números não forem iguais, há um teste que falha.
3. **Faça os ficheiros das lojas.** No GitHub: *Actions* › *Version for the stores* › *Run
   workflow*, com o ramo `main`. Demora perto de meia hora. Se o ficheiro tiver alguma coisa das
   versões de teste, como as medidas de rapidez ou o aviso de rascunho, para e não envia nada.
4. **Android.** Abra a execução que terminou e descarregue `i-ching-for-life.aab`, em *Artifacts*
   (fica lá 7 dias). Na [Play Console](https://play.google.com/console): *Testar e lançar* ›
   *Produção* › *Criar nova versão*, carregue o ficheiro, escreva as novidades e envie para revisão.
5. **iPhone e iPad.** O ficheiro já foi enviado. Em
   [App Store Connect](https://appstoreconnect.apple.com) aparece em *TestFlight* passados alguns
   minutos. Experimente-o no seu iPhone com a aplicação TestFlight. Depois, em *Distribuição*, crie
   a versão, escolha esse ficheiro, escreva as novidades e envie para revisão.
6. **Antes de enviar, confirme** que nada disto mudou: a aplicação não recolhe dados, não tem
   anúncios nem compras, e não usa a rede. É o que está declarado nas duas lojas. Se um dia mudar,
   mudam também as declarações e a página de privacidade.

Se algo correr mal depois de publicar: na Play Console pode parar o lançamento; na App Store pode
retirar a aplicação da venda. Nenhuma das lojas deixa voltar à versão anterior. A correção é sempre
uma versão nova, com um número maior.

## Ligar e desligar uma tradução

Cada tradução dos hexagramas e cada língua da aplicação é um módulo com um interruptor. Muda-se no
site do GitHub ou pedindo ao Claude, e vale a partir da versão seguinte:

- **Traduções** (Legge, Wilhelm): em `content/editions.json`, troque `"on": true` por `"on": false`.
  Sai das Definições e da página «As traduções», e quem a tinha escolhido passa a ler o nosso texto.
  As leituras guardadas com ela continuam a mostrar as palavras que foram lidas.
  As lojas dão o nome às duas: antes da versão seguinte, mude também a descrição (`store/`), o
  `README.md` e as notas para a Apple (`docs/app-review-notes.md`), e copie os textos novos para as
  lojas. Se ficar algum para trás, um teste falha e diz qual.
- **Línguas da aplicação**: o mesmo em `content/languages.json`. As duas listas de línguas dos
  telemóveis têm de acompanhar; se alguma ficar para trás, um teste falha e diz qual.

Desligada, a tradução não aparece, mas o ficheiro continua dentro da aplicação. Para o retirar de vez,
por exemplo se acabar uma licença, peça ao Claude que apague também a pasta.

## Uma só vez: as contas

As duas lojas pedem o número **D-U-N-S** da empresa. É gratuito, mas pode demorar até 30 dias:
[ver se a Cristallumnis já tem um](https://www.dnb.com/duns-number/lookup.html). O nome e a morada
têm de ser iguais aos dos registos da empresa.

- **Google:** conta de *organização* na [Play Console](https://play.google.com/console/signup).
  O nome legal, a morada, o D-U-N-S, um e-mail e um telefone da empresa ficam à vista de todos na
  loja.
- **Apple:** inscrição da empresa no
  [Apple Developer Program](https://developer.apple.com/programs/enroll/), 99 USD por ano. Pede um
  site da empresa a funcionar e um e-mail do mesmo domínio.
- Nas duas, é preciso declarar se a empresa é *comerciante* para a lei europeia dos serviços
  digitais. Sem isso a aplicação não aparece na União Europeia.

## Uma só vez: a página de privacidade

No GitHub: *Settings* › *Pages* › *Source*, escolha *GitHub Actions*. A partir daí, a página publica-se
sozinha no passo 3. Os endereços a dar às lojas estão em
[respostas-das-lojas.md](respostas-das-lojas.md).

## Uma só vez: as chaves

As chaves **nunca** entram no repositório, que é público. Ficam nos segredos do GitHub: *Settings* ›
*Environments* › *New environment*, com o nome `stores`. Em *Deployment branches*, escolha só `main`.
Depois acrescente cada segredo em *Add environment secret*.

| Segredo | O que é |
|---|---|
| `UPLOAD_KEYSTORE_BASE64` | O ficheiro da chave do Android, em texto (ver abaixo) |
| `UPLOAD_KEYSTORE_PASSWORD` | A palavra-passe desse ficheiro |
| `APPLE_TEAM_ID` | *Membership details* em <https://developer.apple.com/account>, 10 caracteres |
| `APP_STORE_KEY_ID` | App Store Connect › *Users and Access* › *Integrations* › chave nova com acesso *Admin* |
| `APP_STORE_ISSUER_ID` | Na mesma página, por cima da lista |
| `APP_STORE_KEY` | O conteúdo do ficheiro `.p8`, que só se descarrega uma vez |

Para fazer a chave do Android, num computador com o Android Studio ou com o Java:

```bash
keytool -genkeypair -keystore upload.jks -storetype PKCS12 -alias upload -keyalg RSA -keysize 4096 -validity 10000
base64 -i upload.jks | pbcopy                                                        # Mac
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$PWD\upload.jks")) | Set-Clipboard   # Windows
```

Guarde o ficheiro e a palavra-passe fora do computador. Se os perder, a Google deixa trocar esta
chave, porque a que assina o que as pessoas instalam fica com ela (*Assinatura de apps do Google
Play*, que aceita ao criar a aplicação).
