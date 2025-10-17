

import { describe, expect, it } from "vitest";
import { Cl } from "@hirosystems/clarinet-sdk";

// Simnet is globally available via vitest-environment-clarinet
declare const simnet: any;

const accounts = simnet.getAccounts();
const address1 = accounts.get("wallet_1")!;
const address2 = accounts.get("wallet_2")!;

const contractName = "Crypto-Credit-Scoring-System";

describe("Crypto Credit Scoring System", () => {
  it("ensures simnet is well initialised", () => {
    expect(simnet.blockHeight).toBeDefined();
  });

  describe("User Management", () => {
    it("initializes user successfully", () => {
      const { result } = simnet.callPublicFn(contractName, "initialize-user", [], address1);
      expect(result).toBeOk(Cl.bool(true));
    });

    it("records payment and updates score", () => {
      // Initialize user first
      simnet.callPublicFn(contractName, "initialize-user", [], address1);
      
      const { result } = simnet.callPublicFn(contractName, "record-payment", [Cl.uint(150)], address1);
      expect(result).toBeOk(Cl.bool(true));
    });
  });

  describe("Credit Score Report Generation", () => {
    it("generates detailed credit report successfully", () => {
      // Setup user with payment history first
      simnet.callPublicFn(contractName, "initialize-user", [], address1);
      simnet.callPublicFn(contractName, "record-payment", [Cl.uint(200)], address1);
      
      const { result } = simnet.callPublicFn(contractName, "generate-detailed-report", [], address1);
      expect(result).toBeOk(Cl.uint(0)); // First report ID should be 0
      
      // Verify report was created
      const reportCount = simnet.callReadOnlyFn(contractName, "get-user-report-count", [Cl.principal(address1)], address1);
      expect(reportCount.result).toBeOk(Cl.uint(1));
    });

    it("generates summary report successfully", () => {
      // Setup user with payment history
      simnet.callPublicFn(contractName, "initialize-user", [], address1);
      simnet.callPublicFn(contractName, "record-payment", [Cl.uint(150)], address1);
      
      const { result } = simnet.callPublicFn(contractName, "generate-summary-report", [], address1);
      expect(result).toBeOk(Cl.uint(0));
    });

    it("generates risk assessment successfully", () => {
      // Setup user with payment history
      simnet.callPublicFn(contractName, "initialize-user", [], address1);
      simnet.callPublicFn(contractName, "record-payment", [Cl.uint(180)], address1);
      
      const { result } = simnet.callPublicFn(contractName, "generate-risk-assessment", [], address1);
      expect(result).toBeOk(Cl.uint(0));
    });

    it("fails to generate report without payment history", () => {
      // Initialize new user without payments
      simnet.callPublicFn(contractName, "initialize-user", [], address2);
      
      const { result } = simnet.callPublicFn(contractName, "generate-detailed-report", [], address2);
      expect(result).toBeErr(Cl.uint(108)); // ERR-INSUFFICIENT-HISTORY
    });

    it("tracks report count correctly", () => {
      // Setup user and generate multiple reports
      simnet.callPublicFn(contractName, "initialize-user", [], address1);
      simnet.callPublicFn(contractName, "record-payment", [Cl.uint(120)], address1);
      
      simnet.callPublicFn(contractName, "generate-summary-report", [], address1);
      simnet.callPublicFn(contractName, "generate-detailed-report", [], address1);
      simnet.callPublicFn(contractName, "generate-risk-assessment", [], address1);
      
      const reportCount = simnet.callReadOnlyFn(contractName, "get-user-report-count", [Cl.principal(address1)], address1);
      expect(reportCount.result).toBeOk(Cl.uint(3));
    });

    it("retrieves credit report by ID", () => {
      // Setup user and generate a report first
      simnet.callPublicFn(contractName, "initialize-user", [], address1);
      simnet.callPublicFn(contractName, "record-payment", [Cl.uint(200)], address1);
      simnet.callPublicFn(contractName, "generate-detailed-report", [], address1);
      
      const { result } = simnet.callReadOnlyFn(contractName, "get-credit-report", [
        Cl.principal(address1),
        Cl.uint(0)
      ], address1);
      
      expect(result).toBeOk(expect.objectContaining({
        "report-type": Cl.stringAscii("detailed"),
        "validity-period": Cl.uint(1000)
      }));
    });
  });
});
