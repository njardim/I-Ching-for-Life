# O que responder nas lojas

Para o Nuno. Os textos estão em `store/`, um ficheiro por campo e uma pasta por língua: abra,
copie e cole. As regras foram lidas em 31 de dezembro de 2026; confirme-as no dia do envio.

## Página da aplicação

| Ficheiro | App Store Connect | Play Console |
|---|---|---|
| `name.txt` | Nome (30) | Nome da app (30) |
| `subtitle.txt` | Subtítulo (30) | não tem |
| `short-description.txt` | não tem | Descrição breve (80) |
| `promotional-text.txt` | Texto promocional (170) | não tem |
| `description.txt` | Descrição (4000) | Descrição completa (4000) |
| `keywords.txt` | Palavras-chave (100 bytes) | não tem |
| `captions.txt` | já está dentro das imagens | já está dentro das imagens |

- **Língua principal:** inglês (Reino Unido), que é a que aparece a quem não tem a sua. Acrescente
  português (Portugal). Não escolha português (Brasil).
- **Categoria:** Referência, com Estilo de vida em segundo lugar, na Apple. Livros e referência, na
  Google.
- **Notas para a revisão da Apple:** a caixa de `docs/app-review-notes.md`.

## Privacidade

- **Apple, privacidade da app:** «Não, não recolhemos dados desta app.»
- **Google, segurança dos dados:** não recolhe nem partilha dados. A partilha de uma leitura e a
  cópia de segurança são feitas pela pessoa, para onde ela quiser, e nunca passam por nós.
- **Google, declarações:** sem anúncios, sem contas, sem acesso restrito, sem funcionalidades de
  saúde nem financeiras. Público-alvo: 13 anos ou mais.

## Classificação etária

Responda «não» ou «nenhum» a tudo, exceto a estes três, que são «pouco frequente»:

| Pergunta da Apple | Porquê |
|---|---|
| Álcool, tabaco ou drogas: referências | O vinho aparece em linhas dos hexagramas 5, 29, 47 e 64 |
| Violência realista | O livro fala de castigos antigos (21, 38, 47) e de guerra (7, 63, 64) |
| Armas | Há arcos, flechas e machados (40, 56) |

Dá **13+**. Dizer que não há nada daria 4+, mas um leitor podia mostrar o contrário. As moedas não
são jogo a dinheiro simulado: não se aposta nem se ganha nada. Na Google, o questionário é outro
(IARC): dê as mesmas respostas.

## Cifra (Apple, conformidade de exportação)

A cópia de segurança é cifrada só com o que já vem no iOS. Para esse caso, a Apple
[não pede documentos](https://developer.apple.com/help/app-store-connect/reference/app-information/export-compliance-documentation-for-encryption/).
Quando perguntar que algoritmos a aplicação usa, escolha a resposta que diz que não usa nenhum além
dos do sistema da Apple. A declaração é da empresa: se tiver dúvidas, fale com um advogado antes.

## Preço

Decida-o antes da primeira versão. Na Google, uma aplicação que já foi gratuita
[não pode passar a paga](https://support.google.com/googleplay/android-developer/answer/6334373): seria
preciso publicar outra, com outro identificador. O contrário é possível. O preço é só o da loja: a
aplicação continua sem compras lá dentro.

## Direitos

- **Conteúdo de terceiros (Apple):** sim, e podemos usá-lo. Além do nosso texto, a aplicação tem o
  chinês e as traduções de James Legge (1882) e de Richard Wilhelm (1924), todos do domínio público:
  Legge morreu em 1897 e Wilhelm em 1930. A Apple aceita o que
  [a lei de cada país permite usar](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information).
  As letras têm licença livre, que a aplicação mostra em Licenças.
- **Copyright:** `2027 Cristallumnis, Lda.`, ou o ano em que for publicada.

## Imagens

A aplicação desenha-as, com as legendas de `captions.txt`. O Claude faz isto quando os textos
estiverem aprovados e entrega-lhe a pasta pronta:

```bash
cd app && flutter test tool/draw_store_test.dart tool/draw_icons_test.dart   # em app/build/store/
```

| Pasta, em cada língua | Onde entra |
|---|---|
| `iphone` (1320 × 2868) | iPhone, ecrã grande. A Apple reduz para os outros |
| `ipad` (2064 × 2752) | iPad de 13 polegadas |
| `android-phone` (1080 × 1920) | Telemóvel |
| `android-tablet` (1440 × 2560) | Tablets de 7 e de 10 polegadas |
| `feature-graphic.png` (1024 × 500) | Google, imagem de destaque |
| `icon-512.png` (512 × 512), igual em todas | Google, ícone |

## Páginas públicas

As lojas pedem o endereço de uma política de privacidade e, a Apple, o de uma página de ajuda.
Ficam no GitHub Pages, com o texto que está na aplicação, e publicam-se sozinhas com cada versão para
as lojas. Para as publicar à parte: *Actions* › *Public pages* › *Run workflow*. O e-mail que lá
aparece está em `store/publisher.json`.

| Campo | Português | Inglês |
|---|---|---|
| Política de privacidade | <https://njardim.github.io/I-Ching-for-Life/pt-PT/privacy.html> | <https://njardim.github.io/I-Ching-for-Life/en-GB/privacy.html> |
| URL de assistência (Apple) | <https://njardim.github.io/I-Ching-for-Life/pt-PT/index.html> | <https://njardim.github.io/I-Ching-for-Life/en-GB/index.html> |
