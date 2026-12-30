import * as fs from "fs";
import * as path from "path";
import * as pulumi from "@pulumi/pulumi";
import { getKubernetesProvider } from "./raspberryPiK0s";

export class NfsServer extends pulumi.ComponentResource {
  private static instance: NfsServer | undefined;

  static install(): NfsServer {
    if (!NfsServer.instance) {
      NfsServer.instance = new NfsServer();
    }
    return NfsServer.instance;
  }

  private constructor() {
    super("home-server:index:NfsServer", "nfs-server");
    const nodeLanIp = new pulumi.Config("raspberrypi").require("nodeLanIp");
    const script = fs.readFileSync(path.join(__dirname, "..", "scripts", "ensure-nfs.sh"), "utf8");

    getKubernetesProvider().runCommand("ensure-nfs", `export NODE_LAN_IP=${nodeLanIp}\n${script}`, { parent: this });

    this.registerOutputs({});
  }
}
