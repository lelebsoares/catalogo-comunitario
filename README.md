Catálogo Comunitário

Projeto desenvolvido em Flutter para consultar um catálogo de obras. O aplicativo permite fazer login, pesquisar e filtrar itens, visualizar detalhes, adicionar favoritos e enviar avaliações.

Como executar o projeto

Sobre o projeto

O aplicativo utiliza uma API para buscar as informações das obras.

As principais funcionalidades são:

Cadastro e login de usuários;

Consulta do catálogo;

Busca por nome;

Filtro por categoria;

Carregamento de mais itens conforme a rolagem da tela;

Visualização dos detalhes de cada obra;

Adição e remoção de favoritos;

Consulta dos favoritos mesmo sem internet, utilizando os dados salvos;

Envio de avaliações.

Organização do código

O projeto foi dividido em pastas para facilitar a organização:

screens: contém as telas do aplicativo, como login, cadastro, catálogo, detalhes e favoritos.

models: contém as classes que representam os dados recebidos da API.

providers: controla os estados e as informações utilizadas pelas telas.

repositories: faz a comunicação entre o aplicativo e a API.

core/services: contém os serviços de comunicação, armazenamento do token e cache dos favoritos.

core/constants: contém as configurações e os endereços da API.

Gerenciamento de estado

Foi utilizado o Provider para gerenciar os estados do aplicativo.

Com ele, as telas conseguem acessar as informações e atualizar automaticamente quando algum dado é alterado.

Os principais arquivos são AuthProvider, responsável pela autenticação, e ItemProvider, responsável pelo catálogo, busca, filtros e paginação.

Autenticação

A comunicação com a API é feita utilizando o Dio.

O token recebido após o login é armazenado com o pacote flutter_secure_storage, evitando que fique salvo diretamente no código ou em um armazenamento comum.

Também foi utilizado um interceptor para enviar o token nas requisições protegidas.

Quando a API retorna erro 401, o aplicativo apaga o token e encerra a sessão do usuário.

Busca e paginação

A busca possui um intervalo de 500 milissegundos (debounce), evitando enviar uma requisição para cada letra digitada.

O catálogo também utiliza paginação, carregando mais obras conforme o usuário desce a tela.

Os filtros por categoria podem ser utilizados junto com a busca.

Favoritos e avaliações
Os favoritos são obtidos pela API e armazenados localmente utilizando shared_preferences. Assim, quando não há conexão com a internet, o aplicativo pode apresentar a última lista de favoritos salva.
Na tela de detalhes, o usuário também pode enviar uma avaliação para a obra.

Estados das telas
Foram utilizados quatro estados principais durante o carregamento das informações:

Carregando: enquanto os dados estão sendo buscados.
Sucesso: quando os dados são carregados.
Vazio: quando não existem itens para apresentar.
Erro: quando acontece algum problema na requisição.

Tecnologias utilizadas
-Flutter;
-Dart;
-Provider;
-Dio;
-Flutter Secure Storage;
-Shared Preferences;
-Cached Network Image.
