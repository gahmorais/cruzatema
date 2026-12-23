# CruzaTema na Play Console

Respostas para cadastrar o app. Mantenha em sintonia com
`politica-privacidade.md`: a Segurança dos dados precisa repetir a tabela da
seção 3 da política.

## Ficha da loja

- **Nome do app (30):** CruzaTema: Palavras Cruzadas
- **Categoria:** Jogos → Palavras
- **Tags:** palavras cruzadas, quebra-cabeça de palavras, jogos offline
- **E-mail de contato:** {{EMAIL}} · **Site:** https://geasoftware.com.br (é o domínio do `app-ads.txt`)
- **Política de privacidade:** https://geasoftware.com.br/cruzatema/privacidade
- **Imagens:** ícone `docs/store/play-icon-512.png`, recurso gráfico `docs/store/feature_graphic_1024x500.png`, screenshots de celular em `docs/store/screenshots/android_phone/` (1080×1920, 9:16). Todos saem de `tool/app_icon/make_icons.py`, menos os screenshots.

### Breve descrição (até 80)

Palavras cruzadas por tema: Brasil, ciência, futebol, cinema e mais. Offline.

### Descrição completa (até 4.000)

Palavras cruzadas em português, organizadas por tema, para quem gosta de aprender enquanto joga.

Cada tema reúne puzzles com dicas escritas e revisadas por nós, com cuidado de verdade:

• Brasil: capitais, estados, siglas, gentílicos e cartões-postais
• Culinária brasileira: pratos, doces, ingredientes e utensílios de norte a sul
• Fauna e flora: bichos e plantas dos nossos biomas
• Ciência: química, física, biologia e os cientistas que fizeram história
• Espaço sideral: planetas, estrelas, constelações e a corrida espacial
• Futebol: posições, regras, dribles e o vocabulário da bola
• Cinema: gêneros, bastidores, festivais e o cinema brasileiro

Dois jeitos de jogar:
• Americanas: a grade numerada com a lista de dicas
• Diretas: as dicas dentro da própria grade, com setas

E mais:
• Desafio do dia: um puzzle novo por dia, com sequência de dias seguidos
• Três níveis de dificuldade em cada tema
• Dicas de letra ou de palavra quando você empacar
• Teclado próprio, grande e confortável
• Seu progresso fica salvo, e você continua de onde parou
• Funciona sem internet: jogue no avião, no metrô ou na fila
• Sem cadastro e sem login

O CruzaTema é gratuito, com anúncios. Para jogar sem anúncios e ganhar 3 dicas grátis por dia, faça a compra única "Remover anúncios".

## Conteúdo do app

- **Público-alvo:** 18 anos ou mais (decisão de 2026-12-20). Não é direcionado a crianças; fica fora da Política para Famílias.
- **Anúncios:** sim, contém anúncios.
- **Classificação de conteúdo (IARC):** jogo de palavras sem violência, sexo, linguagem imprópria, jogos de azar ou interação entre usuários. Compras de bens digitais: sim (sem itens aleatórios nem moeda virtual). Resultado no Brasil (2026-12-20): **14 anos**, sem descritores de conteúdo, com o elemento interativo "Compras no Jogo". O motivo é o eixo de Interatividade da ClassInd (Portaria MJSP nº 1.048/2025 e ECA Digital, em vigor desde março de 2026): compras on-line com dinheiro real levam a 14 anos ("não recomendado para menores de 14"), e só anúncios levariam a 12. As referências a álcool do tema de culinária (cachaça, pinga, caipirinha, quentão, cerveja, vinho) não geraram descritor.
- **Acesso ao app:** todo o app funciona sem login.
- **Apps governamentais / financeiros / saúde / notícias:** não.
- **ID de publicidade:** sim, usado para publicidade (SDK do AdMob).

## Segurança dos dados

Respostas gerais:

- O app coleta ou compartilha dados do usuário? **Sim** (pelo SDK do AdMob).
- Todos os dados são criptografados em trânsito? **Sim**.
- O usuário pode pedir a exclusão dos dados? **Não se aplica a dados guardados pelo app**: nada vai para servidor próprio; os dados no aparelho somem ao desinstalar. Responder conforme a orientação do Google para apps sem conta.

Tipos de dados (todos coletados pelo SDK do AdMob, nenhum pelo servidor da GeA, que não existe):

| Tipo na Play Console | Coletado | Compartilhado | Opcional | Finalidades |
|---|---|---|---|---|
| Local → Local aproximado (derivado do IP) | Sim | Sim | Não | Publicidade ou marketing; Prevenção de fraudes, segurança e conformidade |
| Atividade no app → Interações com o app (exibições e toques em anúncios) | Sim | Sim | Não | Publicidade ou marketing; Análise |
| Informações e desempenho do app → Registros de falhas; Diagnóstico | Sim | Sim | Não | Análise; Prevenção de fraudes |
| IDs do dispositivo ou outros → ID de publicidade | Sim | Sim | Não | Publicidade ou marketing; Prevenção de fraudes |

Não declarar: informações pessoais, financeiras (a compra é processada pelo Google Play, que já declara isso), mensagens, fotos, áudio, arquivos, agenda, contatos, saúde, histórico de navegação. Progresso e compra ficam **só no aparelho**, e o Google não considera "coletado" o que não sai do aparelho.

## Produto no app

- **ID:** `remove_ads` (não consumível; não pode mudar depois de criado)
- **Nome:** Remover anúncios
- **Descrição:** Jogue sem anúncios e ganhe 3 dicas grátis por dia. Compra única.
- **Preço:** R$ 14,90 (decisão de 2026-12-19)
- **Ícone:** `docs/store/product-remove-ads-512.png` (megafone riscado; PNG 32 bits, 512×512, sem texto, como pede a Play Console). Sai de `tool/app_icon/make_icons.py`.
- **Opção de compra:** tipo Comprar, marcada como compatível com versões anteriores (o plugin `in_app_purchase` consulta o produto do jeito antigo).

## AdMob

- App ID e os 3 blocos (banner, intersticial, premiado) vão em `apps/cruzatema/env/prod.json` (fora do git).
- `app-ads.txt` já publicado em https://geasoftware.com.br/app-ads.txt (mesma conta do Retro 99). Depois de publicar o app, vincular a ficha da Play ao app no AdMob para a verificação.
