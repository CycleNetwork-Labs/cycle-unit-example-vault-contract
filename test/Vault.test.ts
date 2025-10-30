import * as helpers from "@nomicfoundation/hardhat-network-helpers";
import { HardhatEthersSigner } from "@nomicfoundation/hardhat-ethers/signers";
import { expect } from "chai";
import { ethers } from "hardhat";
import { GenericERC20, Vault } from "../typechain-types";

const WITHDRAW_ROLE =
  "0x5d8e12c39142ff96d79d04d15d1ba1269e4fe57bb9d26f43523628b34ba108ec";
const TOKEN_SET_ROLE =
  "0xb90b92853c891347c5047e2c54f145cccdebfa1eb15d9d3d1dd474faea3fdc63";

describe("CallExecutor", function () {
  let vaultContract: Vault;
  let erc20Contract: GenericERC20;
  let initlaAdmin: HardhatEthersSigner;
  let operator: HardhatEthersSigner;
  let user: HardhatEthersSigner;
  let snapshot: helpers.SnapshotRestorer;

  before(async () => {
    [initlaAdmin, operator, user] = await ethers.getSigners();

    vaultContract = await ethers.deployContract("Vault", [initlaAdmin]);
    erc20Contract = await ethers.deployContract("GenericERC20", [
      "USDT",
      "USDT",
      18,
    ]);

    expect(await vaultContract.WITHDRAW_ROLE()).eq(WITHDRAW_ROLE);
    expect(await vaultContract.TOKEN_SET_ROLE()).eq(TOKEN_SET_ROLE);

    await vaultContract.setTokens([erc20Contract], [10n]);
    expect(await vaultContract.maxAmountPerDeposit(erc20Contract)).eq(10n);

    await vaultContract.grantRole(WITHDRAW_ROLE, operator);

    await erc20Contract.mint(user, ethers.parseEther("1"));
    await erc20Contract
      .connect(user)
      .approve(vaultContract, ethers.parseEther("10000"));

    snapshot = await helpers.takeSnapshot();
  });

  beforeEach(async function () {
    await snapshot.restore();
  });

  it("only xxx_ROLE can call", async () => {
    await expect(vaultContract.connect(user).setTokens([erc20Contract], [100n]))
      .to.be.revertedWithCustomError(
        vaultContract,
        "AccessControlUnauthorizedAccount"
      )
      .withArgs(
        user,
        "0xb90b92853c891347c5047e2c54f145cccdebfa1eb15d9d3d1dd474faea3fdc63"
      );

    await expect(
      vaultContract.connect(user).withdraw(user, erc20Contract, 1000)
    )
      .to.be.revertedWithCustomError(
        vaultContract,
        "AccessControlUnauthorizedAccount"
      )
      .withArgs(
        user,
        "0x5d8e12c39142ff96d79d04d15d1ba1269e4fe57bb9d26f43523628b34ba108ec"
      );
  });

  it("deposit and withdraw", async () => {
    expect(await vaultContract.userDeposited(user, erc20Contract)).eq(0n);
    await expect(
      vaultContract.connect(user).deposit(user, erc20Contract, 11n)
    ).to.be.revertedWithCustomError(vaultContract, "InvalidAmount");

    await vaultContract.connect(user).deposit(user, erc20Contract, 10n);
    expect(await vaultContract.userDeposited(user, erc20Contract)).eq(10n);

    expect(await erc20Contract.balanceOf(operator)).eq(0n);
    await vaultContract
      .connect(operator)
      .withdraw(operator, erc20Contract, 11n);
    expect(await erc20Contract.balanceOf(operator)).eq(10n);
  });
});
