{
  types,
  promise,
  ...
}: {
  options = {
    extraSettings = {
      type = types.attrs;
      default = {};
    };

    # use `btm -C default.toml` to see all options
    settings.default = promise ({options}:
      {
        # styles.theme = "nord";

        cpu = {
          default = "average";
          left_legend = true;
        };

        memory_graph.legend_position = "top-left";
        network_graph.legend_position = "top-left";

        flags.show_table_scroll_position = true;

        processes = {
          default_tree = true;
          default_memory_value = true;
          process_command = false;
          columns = [
            "PID"
            "Name"
            "CPU%"
            "Mem"
            "GPU%"
            "GMem"
            # "Time"
            "User"
            # "R/s"
            # "W/s"
            "State"
            "Priority"
            # "T.Read"
            # "T.Write"
          ];
        };

        disk.columns = [
          "Disk"
          "Mount"
          "Used"
          "Free"
          "Total"
          "Used%"
          "R/s"
          "W/s"
        ];

        row = [
          {
            ratio = 35;
            child = [
              {
                type = "cpu";
                ratio = 1;
              }
              {
                ratio = 1;
                child = [
                  {type = "temp";}
                  {type = "disk";}
                ];
              }
            ];
          }
          {
            ratio = 25;
            child = [
              {type = "mem";}
              {type = "net";}
            ];
          }
          {
            ratio = 40;
            child = [
              {
                type = "proc";
                default = true;
              }
            ];
          }
        ];
      }
      // options.extraSettings);
  };
}
