{ lib, hostName, ... }:

{
  # Este arquivo provisiona identidades/grupos Kanidm; não declara users.users,
  # grupos Unix nem atributos UID/GID.
  services.kanidm.provision = lib.mkIf (hostName == "galactica") {
    groups = {
      "web-users" = { };
      "wqa-users" = { };
    };

    persons = {
      otavio = {
        displayName = "Otávio Augusto da Silva Ribeiro de Queiroz";
        mailAddresses = [ "otavio@wqueiroz.adv.br" ];
        groups = [ "users" "web-users" "wqa-users" ];
      };
    };
  };

}
