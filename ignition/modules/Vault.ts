import { buildModule } from "@nomicfoundation/hardhat-ignition/modules";

const VaultModule = buildModule("VaultModule", (m) => {
  const initialAdmin = m.getParameter("initialAdmin");
  const cycleAsset = m.getParameter("cycleAsset");

  const vault = m.contract("Vault", [initialAdmin, cycleAsset]);

  return { vault };
});

export default VaultModule;
