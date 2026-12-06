// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {IERC20Metadata} from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @notice Test MVP. Terms are immutable per deal. No administrator withdrawals.
contract GuaranteeEscrow is ReentrancyGuard {
    using SafeERC20 for IERC20;
    enum State { Proposed, Accepted, Funded, Submitted, Closed }
    struct Terms {
        address provider;
        uint256 amount;
        uint64 fundingDeadline;
        uint64 deliveryDeadline;
        uint64 reviewPeriod;
        bytes32 termsHash;
    }
    struct Deal {
        address client;
        Terms terms;
        uint64 submittedAt;
        bytes32 evidenceHash;
        uint8 cancellationVotes;
        State state;
    }
    IERC20 public immutable token;
    uint256 public immutable feeBps;
    address public immutable feeRecipient;
    uint256 public constant feeCap = 10e6;
    uint256 public constant policyVersion = 4;
    uint256 public nextDealId = 1;
    uint256 public locked;
    uint256 public totalClaimable;
    mapping(uint256 => Deal) private deals;
    mapping(address => uint256) public claimable;
    error Invalid();
    event Created(uint256 indexed id, address indexed client, address indexed provider);
    event Transition(uint256 indexed id, State state);
    event Evidence(uint256 indexed id, bytes32 evidenceHash);
    event Cancellation(uint256 indexed id, address indexed party);
    event Settled(uint256 indexed id, uint256 refund, uint256 providerNet, uint256 fee);
    event TermsAccepted(uint256 indexed id, address participant);
    event Withdrawn(address indexed recipient, uint256 amount);

    constructor(IERC20 token_, uint256 feeBps_, address recipient_) {
        if (address(token_).code.length == 0 || feeBps_ != 150 || recipient_ == address(0)) revert Invalid();
        if (IERC20Metadata(address(token_)).decimals() != 6) revert Invalid();
        token = token_; feeBps = feeBps_; feeRecipient = recipient_;
    }
    function getDeal(uint256 id) external view returns (Deal memory) { return _deal(id); }
    function _deal(uint256 id) internal view returns (Deal storage d) {
        if (id == 0 || id >= nextDealId) revert Invalid();
        d = deals[id];
    }
    function settlementFee(uint256 amount) public view returns (uint256) {
        // Divide first to avoid overflow; amounts above the threshold hit the cap.
        if (amount >= (feeCap * 10000 + feeBps - 1) / feeBps) return feeCap;
        return amount * feeBps / 10000;
    }
    function _receive(uint256 amount) internal {
        uint256 beforeBalance = token.balanceOf(address(this));
        token.safeTransferFrom(msg.sender, address(this), amount);
        if (token.balanceOf(address(this)) - beforeBalance != amount) revert Invalid();
    }
    function createDeal(Terms calldata t) external nonReentrant returns (uint256 id) {
        if (t.provider == address(0) || t.provider == msg.sender || t.amount < 1e6 ||
            t.fundingDeadline <= block.timestamp || t.deliveryDeadline <= t.fundingDeadline ||
            t.reviewPeriod == 0 || t.reviewPeriod > 365 days || t.termsHash == bytes32(0)) revert Invalid();
        id = nextDealId++;
        deals[id].client = msg.sender; deals[id].terms = t;
        emit Created(id, msg.sender, t.provider);
    }
    function acceptDeal(uint256 id) external {
        Deal storage d = _deal(id);
        if (msg.sender != d.terms.provider || d.state != State.Proposed || block.timestamp >= d.terms.fundingDeadline) revert Invalid();
        d.state = State.Accepted;
        emit TermsAccepted(id, msg.sender); emit Transition(id, d.state);
    }
    function fund(uint256 id) external nonReentrant {
        Deal storage d = _deal(id);
        if (msg.sender != d.client || d.state != State.Accepted || block.timestamp >= d.terms.fundingDeadline) revert Invalid();
        uint256 total = d.terms.amount;
        d.state = State.Funded; locked += total;
        _receive(total);
        emit Transition(id, d.state);
    }
    function submitDelivery(uint256 id, bytes32 evidence) external {
        Deal storage d = _deal(id);
        if (msg.sender != d.terms.provider || d.state != State.Funded || block.timestamp >= d.terms.deliveryDeadline || evidence == bytes32(0)) revert Invalid();
        d.evidenceHash = evidence; d.submittedAt = uint64(block.timestamp); d.state = State.Submitted;
        emit Evidence(id, evidence); emit Transition(id, d.state);
    }
    function approve(uint256 id) external {
        Deal storage d = _deal(id);
        if (msg.sender != d.client || d.state != State.Submitted) revert Invalid();
        _settle(id, d, d.terms.amount);
    }
    function claimAfterReview(uint256 id) external {
        Deal storage d = _deal(id);
        if (d.state != State.Submitted || block.timestamp < uint256(d.submittedAt) + d.terms.reviewPeriod) revert Invalid();
        _settle(id, d, d.terms.amount);
    }
    function refundAfterMissedDeadline(uint256 id) external {
        Deal storage d = _deal(id);
        if (d.state != State.Funded || block.timestamp < d.terms.deliveryDeadline) revert Invalid();
        _settle(id, d, 0);
    }
    function mutualCancel(uint256 id) external {
        Deal storage d = _deal(id);
        if (d.state != State.Funded && d.state != State.Submitted) revert Invalid();
        uint8 vote = msg.sender == d.client ? 1 : msg.sender == d.terms.provider ? 2 : 0;
        if (vote == 0 || d.cancellationVotes & vote != 0) revert Invalid();
        d.cancellationVotes |= vote; emit Cancellation(id, msg.sender);
        if (d.cancellationVotes == 3) _settle(id, d, 0);
    }
    function _settle(uint256 id, Deal storage d, uint256 gross) internal {
        // Every funded closure pays once, from the recipient's allocation.
        if (gross != 0 && gross != d.terms.amount) revert Invalid();
        uint256 fee = settlementFee(d.terms.amount);
        uint256 providerNet = gross == 0 ? 0 : gross - fee;
        uint256 refund = gross == 0 ? d.terms.amount - fee : 0;
        d.state = State.Closed; locked -= d.terms.amount; totalClaimable += d.terms.amount;
        claimable[d.client] += refund; claimable[d.terms.provider] += providerNet;
        claimable[feeRecipient] += fee;
        emit Settled(id, refund, providerNet, fee); emit Transition(id, d.state);
    }
    function withdraw() external nonReentrant {
        uint256 amount = claimable[msg.sender];
        if (amount == 0) revert Invalid();
        claimable[msg.sender] = 0; totalClaimable -= amount;
        token.safeTransfer(msg.sender, amount); emit Withdrawn(msg.sender, amount);
    }
}
