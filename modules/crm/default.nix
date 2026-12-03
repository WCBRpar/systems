{ config, lib, pkgs, hostName, ... }:

let
  # 1. Baixa o script do Odoo durante o build do NixOS (imutável e seguro)
  odooMailgateScript = pkgs.fetchurl {
    url = "https://wcbrpar.com/mail/static/scripts/odoo-mailgate.py";
    sha256 = "sha256-35byM0eJSqEYFMdS4RBMttaDM58izCQOiTqwqW74V9g="; 
  };

  # 2. Cria um wrapper shell que chama o script com os parâmetros corretos
  mailgateWrapper = pkgs.writeShellScript "odoo-mailgate-wrapper" ''
    #!/bin/sh

    SECRET=$(cat ${config.age.secrets.odoo-mail-service-token.path})
    
    exec ${pkgs.python3}/bin/python3 ${odooMailgateScript} \
      --host=192.168.13.20 \
      --port=8069 \
      -u 8 \
      -p "$SECRET" \
      -d oddb-wcbrpar
  '';
in

{

  # imports = [ ./patches.nix ];
  
  age.secrets = {

    # Token do Odoo mail service account
    odoo-mail-service-token = {
      file = ../../secrets/odooMailServiceToken.age;
      mode = "640";
      owner = "root";
      group = "root";
    };

    #  Pasword do Kanidm do mail-sender
    # kanidm-mail-sender-password = {
    #   file = ../../secrets/kanidmMailSenderPassword.age;
    #   mode = "600";
    #   owner = "kanidm";
    #   group = "kanidm";
    # };
 
  };

  services = {
    traefik = lib.mkIf (config.networking.hostName == "galactica") {
      dynamicConfigOptions = {
        http = {
          routers = {
            OD-WPR = {
              rule = "Host(`crm.wcbrpar.com`) || Host(`crm.redcom.digital`) || Host(`news.redcom.digital`) || Host(`n.redcom.digital`)";
              service = "odoo-service";
              entrypoints = ["websecure"];
              tls.certResolver = "cloudflare";
              middlewares = ["dbfilter-wcbrpar"];
            };
            OD-ADF = {
              rule = "Host(`novo.adufms.org.br`) || Host(`adufms.redcom.digital`)";
              service = "odoo-service";
              entrypoints = ["websecure"];
              tls.certResolver = "cloudflare";
              middlewares = ["dbfilter-adufms"];
            };
            OD-BRT = {
              rule = "Host(`brtintas.redcom.digital`) || Host(`brtintas.com.br`) || Host(`brtintas.eco.br`)";
              service = "odoo-service";
              entrypoints = ["websecure"];
              tls.certResolver = "cloudflare";
              middlewares = ["dbfilter-brtintas"];
            };
            OD-EBK = {
              rule = "Host(`elielkaiowa.redcom.digital`) || Host(`elielkaiowa.com.br`)";
              service = "odoo-service";
              entrypoints = ["websecure"];
              tls.certResolver = "cloudflare";
              middlewares = ["dbfilter-elielkaiowa"];
            };
            OD-FTR = {
              rule = "Host(`fabiotrad.redcom.digital`) || Host(`fabiotrad13.com.br`)";
              service = "odoo-service";
              entrypoints = ["websecure"];
              tls.certResolver = "cloudflare";
              middlewares = ["dbfilter-fabiotrad"];
            };
            OD-GMA = {
              rule = "Host(`gisellemarques.redcom.digital`) || Host(`gisellemarques.com.br`)";
              service = "odoo-service";
              entrypoints = ["websecure"];
              tls.certResolver = "cloudflare";
              middlewares = ["dbfilter-gisellemarques"];
            };
            OD-LUL = {
              rule = "Host(`lulinas.redcom.digital`) || Host(`festaslulinas.com.br`)";
              service = "odoo-service";
              entrypoints = ["websecure"];
              tls.certResolver = "cloudflare";
              middlewares = ["dbfilter-lulinas"];
            };
            OD-P13 = {
              rule = "Host(`pt13ms.redcom.digital`) || Host(`pt13ms.org.br`)";
              service = "odoo-service";
              entrypoints = ["websecure"];
              tls.certResolver = "cloudflare";
              middlewares = ["dbfilter-pt13ms"];
            };
            OD-RBO = {
              rule = "Host(`crbioceanica.redcom.digital`) || Host(`vozesdarotabioceanica.com.br`)";
              service = "odoo-service";
              entrypoints = ["websecure"];
              tls.certResolver = "cloudflare";
              middlewares = ["dbfilter-crbioceanica"];
            };
            OD-LONGPOLLING = {
              rule = "(Host(`crm.wcbrpar.com`) || Host(`crm.redcom.digital`) || Host(`brtintas.redcom.digital`) || Host(`brtintas.com.br`) || Host(`brtintas.eco.br`) || Host(`elielkaiowa.redcom.digital`) || Host(`elielkaiowa.com.br`) || Host(`fabiotrad.redcom.digital`) || Host(`fabiotrad13.com.br`) || Host(`gisellemarques.redcom.digital`) || Host(`gisellemarques.com.br`) || Host(`novo.adufms.org.br`) || Host(`adufms.redcom.digital`) || Host(`pt13ms.redcom.digital`) || Host(`pt13ms.org.br`) || Host(`lulinas.redcom.digital`) || Host(`festaslulinas.com.br`) || Host(`crbioceanica.redcom.digital`) || Host(`vozesdarotabioceanica.com.br`)) && PathPrefix(`/websocket`)";
              service = "odoo-longpolling-service";
              entrypoints = ["websecure"];
              tls.certResolver = "cloudflare";
            };
          };
          middlewares = {
            dbfilter-wcbrpar = {
              headers = {
                customRequestHeaders = {
                  # X-Odoo-dbfilter = "^WCBRpar$";
                  X-Odoo-dbfilter = ".*";
                };
              };
            };
            dbfilter-adufms = {
              headers = {
                customRequestHeaders = {
                  X-Odoo-dbfilter = "^oddb-adufms$";
                };
              };
            };
            dbfilter-brtintas = {
              headers = {
                customRequestHeaders = {
                  X-Odoo-dbfilter = "^oddb-brtintas$";
                };
              };
            };
            dbfilter-elielkaiowa = {
              headers = {
                customRequestHeaders = {
                  X-Odoo-dbfilter = "^oddb-elielkaiowa$";
                };
              };
            };
            dbfilter-fabiotrad = {
              headers = {
                customRequestHeaders = {
                  X-Odoo-dbfilter = "^oddb-fabiotrad$";
                };
              };
            };
            dbfilter-gisellemarques = {
              headers = {
                customRequestHeaders = {
                  X-Odoo-dbfilter = "^oddb-gisellemarques$";
                  X-Forwarded-Host = "gisellemarques.redcom.digital";
                  X-Forwarded-Proto = "https";
                  X-Forwarded-For = "$remote_addr";
                };
              };
            };
            dbfilter-lulinas = {
              headers = {
                customRequestHeaders = {
                  X-Odoo-dbfilter = "^oddb-wcbrpar$";
                };
              };
            };
            dbfilter-pt13ms = {
              headers = {
                customRequestHeaders = {
                  X-Odoo-dbfilter = "^oddb-pt13ms$";
                };
              };
            };
            dbfilter-crbioceanica = {
              headers = {
                customRequestHeaders = {
                  X-Odoo-dbfilter = "^oddb-crbioceanica$";
                  X-Forwarded-Host = "crbioceanica.redcom.digital";
                  X-Forwarded-Proto = "https";
                  X-Forwarded-For = "$remote_addr";
                };
              };
            };

          };
          services = {
            odoo-service.loadBalancer.servers = [{ url = "http://pegasus.wcbrpar.com:8011"; }];
            odoo-longpolling-service.loadBalancer.servers = [{ url = "http://pegasus.wcbrpar.com:8072"; }];
          };
        };
      };
    };

    # Cria Alias no PostFix para que o odoo possa receber e-mails
    postfix.virtual = lib.mkIf (config.networking.hostName == "galactica") ''
      odoo-inbound@wcbrpar.com      |${mailgateWrapper}
      odoo-inbound@redcom.digital   |${mailgateWrapper}
      odoo-inbound@walcor.com.br    |${mailgateWrapper}
      odoo-inbound@wqueiroz.adv.br  |${mailgateWrapper}
    '';

    odoo = lib.mkIf (config.networking.hostName == "pegasus") {
      enable = true;
      package = pkgs.odoo-latest.override { addons = config.services.odoo.addons; };
      domain = "redcom.digital";
      
      settings = {
        options = {
          http_port = 8011;
          gevent_port = 8072;
          listen_addresses = "localhost, 192.168.13.20";
          db_host = "localhost";
          db_port = 5432;
          db_user = "odoo";
          admin_passwd = builtins.readFile config.age.secrets.odoo-databasekey.path;
          db_password = builtins.readFile config.age.secrets.odoo-databasekey.path;
          list_db = true;                # Habilita gerenciador web (opcional)
          proxy_mode = true;             # Necessário para confiar nos cabeçalhos
          dbfilter = ".*";               # Filtro global permissivo
          server_wide_modules = "base, web, dbfilter_from_header"; # bus_alt_connection
          # Evita banco padrão "odoo" que causa erros de tabela inexistente
          db_name = false;
          data_dir = lib.mkForce "/var/lib/odoo/data";

          
          # Configurações bus_alt_connection
          # imdispatcher_db_host = "localhost";
          # imdispatcher_db_port = 5432;

          # Configurações de Performance
          limit_memory_hard = 1677721600;
          limit_memory_soft = 629145600;
          limit_request = 8192;
          limit_time_cpu = 600;
          limit_time_real = 1200;
          max_cron_threads = 1;
          workers = 8;
        };

      };
      autoInit = false;
      addons = 
        with pkgs.odooAddons; [
          # Módulos específicos PT/Política
          contacts-political-party-PT

          # Módulos base / infraestrutura / sequencias
          base-sequence-option
          # bus-alt-connection
          account-sequence-option

          # Módulos Contabilidade e pagamento (account-payment) 
          account-due-list

          # Módulos multi‑empresa (inter‑company e multi‑company)
          account-invoice-inter-company
          account-multicompany-easy-creation
          base-multi-company
          calendar-event-multi-company
          calendar-event-type-multi-company
          crm-lost-reason-multi-company
          crm-stage-multi-company
          crm-tag-multi-company
          # hr-employee-multi-company - sumiu do respositório
          ir-filters-multi-company
          ir-ui-view-multi-company
          login-all-company
          mail-multicompany
          mail-template-multi-company
          partner-category-multi-company
          partner-multi-company
          pos-category-multicompany
          product-multi-company
          product-multi-company-stock
          product-tax-multicompany-default
          purchase-sale-inter-company
          purchase-sale-stock-inter-company
          res-company-active
          res-company-category
          res-company-code
          res-company-search-view
          res-partner-industry-multi-company
          utm-medium-multi-company
          utm-source-multi-company

          # Módulos Contratos OCA
          contract
          agreement-rebate-partner-company-group
          contract-analytic-tag
          contract-forecast 
          contract-forecast-variable-quantity
          contract-invoice-auto-validate 
          contract-invoice-manually
          contract-invoice-start-end-dates 
          contract-line-successor 
          contract-mandate 
          contract-payment-mode 
          contract-price-revision 
          contract-queue-job 
          contract-refund-on-stop
          contract-sale 
          contract-sale-generation 
          contract-sale-invoicing 
          contract-sale-mandate 
          contract-sale-payment-mode
          contract-sale-transmit-method 
          contract-termination 
          contract-transmit-method
          contract-update-last-date-invoiced
          contract-variable-qty-prorated 
          contract-variable-qty-timesheet 
          contract-variable-quantity 
          product-contract 
          product-contract-recurrence-in-price 
          product-contract-variable-quantity 
          # subscription-oca 

          # Módulos DMS
          dms-odoo      # Nome original dms, utilizado dms-odoo pois existe pacote dms
          dms-auto-classification
          dms-field
          dms-field-auto-classification
          dms-user-role
          hr-dms-field
          web-editor-media-dialog-dms

          # Módulos HR
          hr-employee-relative

          # Módulos de localização brasileira (l10n_br)
          l10n-br-base
          l10n-br-account
          l10n-br-account-due-list
          l10n-br-account-payment-order
          l10n-br-base-l10n-br-compat
          l10n-br-cnpj-search
          l10n-br-coa
          l10n-br-coa-generic
          l10n-br-crm
          l10n-br-crm-cnpj-search
          l10n-br-cte-spec
          l10n-br-currency-rate-update
          l10n-br-fiscal
          l10n-br-fiscal-certificate
          l10n-br-fiscal-dfe
          l10n-br-fiscal-edi
          l10n-br-fiscal-notification
          l10n-br-hr
          l10n-br-hr-contract
          l10n-br-mdfe-spec
          l10n-br-mis-report
          l10n-br-nfe-spec
          l10n-br-nfse
          l10n-br-nfse-focus
          l10n-br-resource
          l10n-br-sped-base
          l10n-br-zip
         
          # Módulo MIS Builder OCA
          mis-builder
          
          # Móduo Reporting Engine OCA
          report-xlsx

          # Módulo Server Brand OCA 
          disable-odoo-online
          mail-debranding
          portal-debranding
          remove-odoo-enterprise
          sale-portal-debranding
          website-debranding

          # Module OCA/ServerTools 
          base-fontawesome
          base-fontawesome-web-editor
          base-technical-user
          dbfilter-from-header
          module-auto-update
          module-change-auto-install
          sequence-python

          # Module Server OCA/Server-UX
          date-range

          # Modulo Social OCA
          mail-gateway
          mail-gateway-whatsapp
          
          # Módulos website
          website-odoo-debranding
          website-whatsapp

          # Product Attributes OCA
          uom-alias

          # Outros módulos (diversos)
          base-name-search-improved
          partner-statement
          base-location
          web-company-color
        ]
      ;
    };
  };

  systemd.services.odoo = {
    serviceConfig = {
      DynamicUser = lib.mkForce false;
      User = "odoo";
      Group = "odoo";
      Restart = "on-failure";
      RestartSec = "5s";
      OOMPolicy = "stop";
    };
    startLimitIntervalSec = 200;
    startLimitBurst = 5;
  };

}
