// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployOurToken} from "../script/DeployOurToken.s.sol";
import {OurToken} from "../src/OurToken.sol";
import {Test} from "forge-std/Test.sol";
import {StdCheats} from "forge-std/StdCheats.sol";

interface MintableToken {
    function mint(address, uint256) external;
}

contract OurTokenTest is StdCheats, Test {
    OurToken public ourToken;
    DeployOurToken public deployer;

    address bob = makeAddr("bob");
    address alice = makeAddr("alice");

    uint256 constant STARTING_BALANCE = 100 ether;

    function setUp() public {
        deployer = new DeployOurToken();
        ourToken = deployer.run();

        // Give Bob some tokens
        vm.prank(msg.sender);
        ourToken.transfer(bob, STARTING_BALANCE);
    }

    /*//////////////////////////////////////////////////////////////
                            INITIALIZATION
    //////////////////////////////////////////////////////////////*/

    function testInitialSupply() public {
        assertEq(ourToken.totalSupply(), deployer.INITIAL_SUPPLY());
    }

    function testUsersCantMint() public {
        vm.expectRevert();
        MintableToken(address(ourToken)).mint(address(this), 1);
    }

    /*//////////////////////////////////////////////////////////////
                               TRANSFERS
    //////////////////////////////////////////////////////////////*/

    function testBobBalance() public {
        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE);
    }

    function testTransfer() public {
        uint256 transferAmount = 25 ether;

        vm.prank(bob);
        ourToken.transfer(alice, transferAmount);

        assertEq(ourToken.balanceOf(alice), transferAmount);
        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE - transferAmount);
    }

    function testTransferEntireBalance() public {
        vm.prank(bob);
        ourToken.transfer(alice, STARTING_BALANCE);

        assertEq(ourToken.balanceOf(bob), 0);
        assertEq(ourToken.balanceOf(alice), STARTING_BALANCE);
    }

    function testTransferZeroTokens() public {
        vm.prank(bob);
        ourToken.transfer(alice, 0);

        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE);
        assertEq(ourToken.balanceOf(alice), 0);
    }

    function testTransferToSelf() public {
        vm.prank(bob);
        ourToken.transfer(bob, 10 ether);

        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE);
    }

    function testTransferFailsIfInsufficientBalance() public {
        vm.prank(alice);

        vm.expectRevert();
        ourToken.transfer(bob, 1);
    }

    /*//////////////////////////////////////////////////////////////
                              ALLOWANCES
    //////////////////////////////////////////////////////////////*/

    function testApprove() public {
        uint256 allowance = 50 ether;

        vm.prank(bob);
        ourToken.approve(alice, allowance);

        assertEq(ourToken.allowance(bob, alice), allowance);
    }

    function testAllowanceCanBeUpdated() public {
        vm.startPrank(bob);

        ourToken.approve(alice, 100 ether);
        ourToken.approve(alice, 40 ether);

        vm.stopPrank();

        assertEq(ourToken.allowance(bob, alice), 40 ether);
    }

    function testTransferFrom() public {
        uint256 amount = 20 ether;

        vm.prank(bob);
        ourToken.approve(alice, amount);

        vm.prank(alice);
        ourToken.transferFrom(bob, alice, amount);

        assertEq(ourToken.balanceOf(alice), amount);
        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE - amount);
    }

    function testTransferFromReducesAllowance() public {
        uint256 allowance = 50 ether;
        uint256 transferAmount = 20 ether;

        vm.prank(bob);
        ourToken.approve(alice, allowance);

        vm.prank(alice);
        ourToken.transferFrom(bob, alice, transferAmount);

        assertEq(ourToken.allowance(bob, alice), allowance - transferAmount);
    }

    function testTransferFromFailsWithoutApproval() public {
        vm.prank(alice);

        vm.expectRevert();
        ourToken.transferFrom(bob, alice, 1 ether);
    }

    function testTransferFromFailsIfAllowanceTooLow() public {
        vm.prank(bob);
        ourToken.approve(alice, 10 ether);

        vm.prank(alice);

        vm.expectRevert();
        ourToken.transferFrom(bob, alice, 20 ether);
    }

    function testTransferFromFailsIfBalanceTooLow() public {
        uint256 hugeAmount = STARTING_BALANCE + 1 ether;

        vm.prank(bob);
        ourToken.approve(alice, hugeAmount);

        vm.prank(alice);

        vm.expectRevert();
        ourToken.transferFrom(bob, alice, hugeAmount);
    }
}
