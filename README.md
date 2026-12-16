# Aurora Joias — prévia da loja

Vitrine responsiva da Aurora Joias, com um catálogo fictício para servir de prévia. Substitua os produtos demonstrativos pelo catálogo que seu irmão autorizou compartilhar.

## O que já está na prévia

- Página inicial, categorias, busca e ordenação por preço.
- Sacola com quantidades, subtotal e miniatura do produto, preservada neste navegador.
- Cadastro/login de clientes via Supabase e fluxo de compra com detalhe do produto, comprar agora, sacola, entrega, pagamento simulado e confirmação.
- Fotos de produto enviadas ao Supabase Storage e exibidas na vitrine e na sacola.
- Layout responsivo para celular e computador.
- Painel demonstrativo em `admin.html` e painel conectado em `admin-live.html`.

## O que ainda depende da conexão

O cadastro/login, endereço e pedido de teste usam Supabase. A sacola fica no navegador. O pagamento do checkout é apenas simulado e não cobra. Não há campos para armazenar número completo ou CVV. Para vender, conecte um processador de pagamento.

## Supabase

- `supabase-config.js` já contém a URL do projeto e a chave publishable recebidas. Essa chave é apropriada para uso no navegador; não coloque chaves `secret` ou `service_role` nesse arquivo.
- `supabase-schema.sql` cria as tabelas iniciais e políticas RLS. Você executou esse arquivo com sucesso.
- `supabase-auth-setup.sql` adiciona a função de perfil de equipe e cria o perfil do cliente ao cadastrar uma conta. Execute-o no **SQL Editor** antes de usar `admin-live.html`.
- `supabase-images-setup.sql` cria a coluna de galeria e o bucket para upload das fotos. Execute-o no **SQL Editor** para que fotos novas sejam guardadas e exibidas.
- `supabase-test-checkout.sql` habilita a criação de pedidos simulados, com escolha entre cartão ou Pix de teste. Execute-o no **SQL Editor** para salvar endereço, pedido, itens e método simulado.
- Para liberar a primeira proprietária: crie sua conta em `admin-live.html`, confirme o e-mail se solicitado e rode `supabase-owner-setup.sql` no SQL Editor, substituindo `YOUR_ACCOUNT_EMAIL` pelo e-mail da conta. O arquivo também inclui o comando comentado para dar o papel `staff` à funcionária. Não compartilhe senhas.
- `admin-live.html` carrega e salva produtos e fotos no Supabase. Apenas a proprietária vê pedidos e clientes; a funcionária pode gerir o catálogo.
- Não é necessário configurar `DATABASE_URL`, `DIRECT_URL` ou senha do Postgres na loja estática.

Para abrir a loja, abra `index.html` no navegador. O painel demonstrativo fica em `admin.html`; o painel conectado ao Supabase fica em `admin-live.html`.
