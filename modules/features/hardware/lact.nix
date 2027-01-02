{
  flake.modules.nixos.lact =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      services.lact = {
        enable = true;
        settings = lib.mkIf (config.dendrix.hostname == "umbreon") {
          # Declarative LACT config for RTX 3060 Laptop GPU (Gigabyte, ~100 W)
          #
          # Captured 2027-01-02 from /etc/lact/config.yaml after load-testing with
          # Unigine-style volumetric benchmark presets: voltage pinned at 868 mV,
          # ~1687-1695 MHz core, ~82-91 W, peak ~76 C, no throttling, no Xid errors.
          # (YAML comments are legal here, so this file is itself a valid config.)
          #
          # What this config does:
          #   - nvidia_gpu_vf_curve: +90 MHz on all points up to 868 mV, then -811 MHz
          #     from 875 mV up. Net effect: stock boost +90, but the GPU can never spend
          #     voltage above the 868 mV operating point (flat curve, undervolt).
          #   - mem_clock_offsets: +900 (GDDR6; LACT reports memory clock in MT/s,
          #     so this shows up as ~+450 MHz on the actual clock).
          #   - power_mizer_mode: Adaptive, fan_control disabled (laptop EC owns fans).
          #
          # Hardware-specific: do NOT copy the VF curve verbatim onto another GPU.
          # Git history is the backup; revert the file to restore a previous state.
          version = 7;
          daemon = {
            log_level = "info";
            admin_group = "wheel";
            disable_clocks_cleanup = false;
          };
          apply_settings_timer = 5;
          gpus = {
            "10DE:2520-1458:1524-0000:01:00.0" = {
              fan_control_enabled = false;
              power_mizer_mode = "Adaptive";
              gpu_clock_offsets = {
                "0" = 0;
                "3" = 0;
                "5" = 0;
                "8" = 0;
              };
              mem_clock_offsets = {
                "0" = 900;
              };
              nvidia_gpu_vf_curve = {
                "0" = {
                  clockspeed_offset = 90;
                  voltage = 450;
                };
                "1" = {
                  clockspeed_offset = 90;
                  voltage = 456;
                };
                "2" = {
                  clockspeed_offset = 90;
                  voltage = 462;
                };
                "3" = {
                  clockspeed_offset = 90;
                  voltage = 468;
                };
                "4" = {
                  clockspeed_offset = 90;
                  voltage = 475;
                };
                "5" = {
                  clockspeed_offset = 90;
                  voltage = 481;
                };
                "6" = {
                  clockspeed_offset = 90;
                  voltage = 487;
                };
                "7" = {
                  clockspeed_offset = 90;
                  voltage = 493;
                };
                "8" = {
                  clockspeed_offset = 90;
                  voltage = 500;
                };
                "9" = {
                  clockspeed_offset = 90;
                  voltage = 506;
                };
                "10" = {
                  clockspeed_offset = 90;
                  voltage = 512;
                };
                "11" = {
                  clockspeed_offset = 90;
                  voltage = 518;
                };
                "12" = {
                  clockspeed_offset = 90;
                  voltage = 525;
                };
                "13" = {
                  clockspeed_offset = 90;
                  voltage = 531;
                };
                "14" = {
                  clockspeed_offset = 90;
                  voltage = 537;
                };
                "15" = {
                  clockspeed_offset = 90;
                  voltage = 543;
                };
                "16" = {
                  clockspeed_offset = 90;
                  voltage = 550;
                };
                "17" = {
                  clockspeed_offset = 90;
                  voltage = 556;
                };
                "18" = {
                  clockspeed_offset = 90;
                  voltage = 562;
                };
                "19" = {
                  clockspeed_offset = 90;
                  voltage = 568;
                };
                "20" = {
                  clockspeed_offset = 90;
                  voltage = 575;
                };
                "21" = {
                  clockspeed_offset = 90;
                  voltage = 581;
                };
                "22" = {
                  clockspeed_offset = 90;
                  voltage = 587;
                };
                "23" = {
                  clockspeed_offset = 90;
                  voltage = 593;
                };
                "24" = {
                  clockspeed_offset = 90;
                  voltage = 600;
                };
                "25" = {
                  clockspeed_offset = 90;
                  voltage = 606;
                };
                "26" = {
                  clockspeed_offset = 90;
                  voltage = 612;
                };
                "27" = {
                  clockspeed_offset = 90;
                  voltage = 618;
                };
                "28" = {
                  clockspeed_offset = 90;
                  voltage = 625;
                };
                "29" = {
                  clockspeed_offset = 90;
                  voltage = 631;
                };
                "30" = {
                  clockspeed_offset = 90;
                  voltage = 637;
                };
                "31" = {
                  clockspeed_offset = 90;
                  voltage = 643;
                };
                "32" = {
                  clockspeed_offset = 90;
                  voltage = 650;
                };
                "33" = {
                  clockspeed_offset = 90;
                  voltage = 656;
                };
                "34" = {
                  clockspeed_offset = 90;
                  voltage = 662;
                };
                "35" = {
                  clockspeed_offset = 90;
                  voltage = 668;
                };
                "36" = {
                  clockspeed_offset = 90;
                  voltage = 675;
                };
                "37" = {
                  clockspeed_offset = 90;
                  voltage = 681;
                };
                "38" = {
                  clockspeed_offset = 90;
                  voltage = 687;
                };
                "39" = {
                  clockspeed_offset = 90;
                  voltage = 693;
                };
                "40" = {
                  clockspeed_offset = 90;
                  voltage = 700;
                };
                "41" = {
                  clockspeed_offset = 90;
                  voltage = 706;
                };
                "42" = {
                  clockspeed_offset = 90;
                  voltage = 712;
                };
                "43" = {
                  clockspeed_offset = 90;
                  voltage = 718;
                };
                "44" = {
                  clockspeed_offset = 90;
                  voltage = 725;
                };
                "45" = {
                  clockspeed_offset = 90;
                  voltage = 731;
                };
                "46" = {
                  clockspeed_offset = 90;
                  voltage = 737;
                };
                "47" = {
                  clockspeed_offset = 90;
                  voltage = 743;
                };
                "48" = {
                  clockspeed_offset = 90;
                  voltage = 750;
                };
                "49" = {
                  clockspeed_offset = 90;
                  voltage = 756;
                };
                "50" = {
                  clockspeed_offset = 90;
                  voltage = 762;
                };
                "51" = {
                  clockspeed_offset = 90;
                  voltage = 768;
                };
                "52" = {
                  clockspeed_offset = 90;
                  voltage = 775;
                };
                "53" = {
                  clockspeed_offset = 90;
                  voltage = 781;
                };
                "54" = {
                  clockspeed_offset = 90;
                  voltage = 787;
                };
                "55" = {
                  clockspeed_offset = 90;
                  voltage = 793;
                };
                "56" = {
                  clockspeed_offset = 90;
                  voltage = 800;
                };
                "57" = {
                  clockspeed_offset = 90;
                  voltage = 806;
                };
                "58" = {
                  clockspeed_offset = 90;
                  voltage = 812;
                };
                "59" = {
                  clockspeed_offset = 90;
                  voltage = 818;
                };
                "60" = {
                  clockspeed_offset = 90;
                  voltage = 825;
                };
                "61" = {
                  clockspeed_offset = 90;
                  voltage = 831;
                };
                "62" = {
                  clockspeed_offset = 90;
                  voltage = 837;
                };
                "63" = {
                  clockspeed_offset = 90;
                  voltage = 843;
                };
                "64" = {
                  clockspeed_offset = 90;
                  voltage = 850;
                };
                "65" = {
                  clockspeed_offset = 90;
                  voltage = 856;
                };
                "66" = {
                  clockspeed_offset = 90;
                  voltage = 862;
                };
                "67" = {
                  clockspeed_offset = 90;
                  voltage = 868;
                };
                "68" = {
                  clockspeed_offset = -811;
                  voltage = 875;
                };
                "69" = {
                  clockspeed_offset = -811;
                  voltage = 881;
                };
                "70" = {
                  clockspeed_offset = -811;
                  voltage = 887;
                };
                "71" = {
                  clockspeed_offset = -811;
                  voltage = 893;
                };
                "72" = {
                  clockspeed_offset = -811;
                  voltage = 900;
                };
                "73" = {
                  clockspeed_offset = -811;
                  voltage = 906;
                };
                "74" = {
                  clockspeed_offset = -811;
                  voltage = 912;
                };
                "75" = {
                  clockspeed_offset = -811;
                  voltage = 918;
                };
                "76" = {
                  clockspeed_offset = -811;
                  voltage = 925;
                };
                "77" = {
                  clockspeed_offset = -811;
                  voltage = 931;
                };
                "78" = {
                  clockspeed_offset = -811;
                  voltage = 937;
                };
                "79" = {
                  clockspeed_offset = -811;
                  voltage = 943;
                };
                "80" = {
                  clockspeed_offset = -811;
                  voltage = 950;
                };
                "81" = {
                  clockspeed_offset = -811;
                  voltage = 956;
                };
                "82" = {
                  clockspeed_offset = -811;
                  voltage = 962;
                };
                "83" = {
                  clockspeed_offset = -811;
                  voltage = 968;
                };
                "84" = {
                  clockspeed_offset = -811;
                  voltage = 975;
                };
                "85" = {
                  clockspeed_offset = -811;
                  voltage = 981;
                };
                "86" = {
                  clockspeed_offset = -811;
                  voltage = 987;
                };
                "87" = {
                  clockspeed_offset = -811;
                  voltage = 993;
                };
                "88" = {
                  clockspeed_offset = -811;
                  voltage = 1000;
                };
                "89" = {
                  clockspeed_offset = -811;
                  voltage = 1006;
                };
                "90" = {
                  clockspeed_offset = -811;
                  voltage = 1012;
                };
                "91" = {
                  clockspeed_offset = -811;
                  voltage = 1018;
                };
                "92" = {
                  clockspeed_offset = -811;
                  voltage = 1025;
                };
                "93" = {
                  clockspeed_offset = -811;
                  voltage = 1031;
                };
                "94" = {
                  clockspeed_offset = -811;
                  voltage = 1037;
                };
                "95" = {
                  clockspeed_offset = -811;
                  voltage = 1043;
                };
                "96" = {
                  clockspeed_offset = -811;
                  voltage = 1050;
                };
                "97" = {
                  clockspeed_offset = -811;
                  voltage = 1056;
                };
                "98" = {
                  clockspeed_offset = -811;
                  voltage = 1062;
                };
                "99" = {
                  clockspeed_offset = -811;
                  voltage = 1068;
                };
                "100" = {
                  clockspeed_offset = -811;
                  voltage = 1075;
                };
                "101" = {
                  clockspeed_offset = -811;
                  voltage = 1081;
                };
                "102" = {
                  clockspeed_offset = -811;
                  voltage = 1087;
                };
                "103" = {
                  clockspeed_offset = -811;
                  voltage = 1093;
                };
                "104" = {
                  clockspeed_offset = -811;
                  voltage = 1100;
                };
                "105" = {
                  clockspeed_offset = -811;
                  voltage = 1106;
                };
                "106" = {
                  clockspeed_offset = -811;
                  voltage = 1112;
                };
                "107" = {
                  clockspeed_offset = -811;
                  voltage = 1118;
                };
                "108" = {
                  clockspeed_offset = -811;
                  voltage = 1125;
                };
                "109" = {
                  clockspeed_offset = -811;
                  voltage = 1131;
                };
                "110" = {
                  clockspeed_offset = -811;
                  voltage = 1137;
                };
                "111" = {
                  clockspeed_offset = -811;
                  voltage = 1143;
                };
                "112" = {
                  clockspeed_offset = -811;
                  voltage = 1150;
                };
                "113" = {
                  clockspeed_offset = -811;
                  voltage = 1156;
                };
                "114" = {
                  clockspeed_offset = -811;
                  voltage = 1162;
                };
                "115" = {
                  clockspeed_offset = -811;
                  voltage = 1168;
                };
                "116" = {
                  clockspeed_offset = -811;
                  voltage = 1175;
                };
                "117" = {
                  clockspeed_offset = -811;
                  voltage = 1181;
                };
                "118" = {
                  clockspeed_offset = -811;
                  voltage = 1187;
                };
                "119" = {
                  clockspeed_offset = -811;
                  voltage = 1193;
                };
                "120" = {
                  clockspeed_offset = -811;
                  voltage = 1200;
                };
                "121" = {
                  clockspeed_offset = -811;
                  voltage = 1206;
                };
                "122" = {
                  clockspeed_offset = -811;
                  voltage = 1212;
                };
                "123" = {
                  clockspeed_offset = -811;
                  voltage = 1218;
                };
                "124" = {
                  clockspeed_offset = -811;
                  voltage = 1225;
                };
                "125" = {
                  clockspeed_offset = -811;
                  voltage = 1231;
                };
                "126" = {
                  clockspeed_offset = -811;
                  voltage = 1237;
                };
              };
            };
          };
          current_profile = null;
          auto_switch_profiles = false;
        };
      };
    };
}
