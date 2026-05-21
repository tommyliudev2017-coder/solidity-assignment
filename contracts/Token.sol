pragma solidity 0.7.0;

import "./IERC20.sol";
import "./IMintableToken.sol";
import "./IDividends.sol";
import "./SafeMath.sol";

contract Token is IERC20, IMintableToken, IDividends {
  // ------------------------------------------ //
  // ----- BEGIN: DO NOT EDIT THIS SECTION ---- //
  // ------------------------------------------ //
  using SafeMath for uint256;
  uint256 public totalSupply;
  uint256 public decimals = 18;
  string public name = "Test token";
  string public symbol = "TEST";
  mapping (address => uint256) public balanceOf;
  // ------------------------------------------ //
  // ----- END: DO NOT EDIT THIS SECTION ------ //  
  // ------------------------------------------ //

  mapping(address => mapping(address => uint256)) private _allowances;
  mapping(address => uint256) private _withdrawableDividends;
  address[] private _tokenHolders;
  mapping(address => uint256) private _tokenHolderIndexPlusOne;

  // IERC20

  function allowance(address owner, address spender) external view override returns (uint256) {
    return _allowances[owner][spender];
  }

  function transfer(address to, uint256 value) external override returns (bool) {
    _transfer(msg.sender, to, value);
    return true;
  }

  function approve(address spender, uint256 value) external override returns (bool) {
    _allowances[msg.sender][spender] = value;
    return true;
  }

  function transferFrom(address from, address to, uint256 value) external override returns (bool) {
    _allowances[from][msg.sender] = _allowances[from][msg.sender].sub(value);
    _transfer(from, to, value);
    return true;
  }

  // IMintableToken

  function mint() external payable override {
    require(msg.value > 0);

    balanceOf[msg.sender] = balanceOf[msg.sender].add(msg.value);
    totalSupply = totalSupply.add(msg.value);

    _syncTokenHolder(msg.sender);
  }

  function burn(address payable dest) external override {
    uint256 amount = balanceOf[msg.sender];

    balanceOf[msg.sender] = 0;
    totalSupply = totalSupply.sub(amount);

    _syncTokenHolder(msg.sender);
    _sendEth(dest, amount);
  }

  // IDividends

  function getNumTokenHolders() external view override returns (uint256) {
    return _tokenHolders.length;
  }

  function getTokenHolder(uint256 index) external view override returns (address) {
    if (index == 0 || index > _tokenHolders.length) {
      return address(0);
    }

    return _tokenHolders[index - 1];
  }

  function recordDividend() external payable override {
    require(msg.value > 0);
    require(totalSupply > 0);

    uint256 supply = totalSupply;
    for (uint256 i = 0; i < _tokenHolders.length; i++) {
      address holder = _tokenHolders[i];
      uint256 share = msg.value.mul(balanceOf[holder]).div(supply);
      _withdrawableDividends[holder] = _withdrawableDividends[holder].add(share);
    }
  }

  function getWithdrawableDividend(address payee) external view override returns (uint256) {
    return _withdrawableDividends[payee];
  }

  function withdrawDividend(address payable dest) external override {
    uint256 amount = _withdrawableDividends[msg.sender];
    _withdrawableDividends[msg.sender] = 0;

    _sendEth(dest, amount);
  }

  function _transfer(address from, address to, uint256 value) internal {
    require(to != address(0));

    if (value == 0) {
      return;
    }

    balanceOf[from] = balanceOf[from].sub(value);
    balanceOf[to] = balanceOf[to].add(value);

    _syncTokenHolder(from);
    _syncTokenHolder(to);
  }

  function _syncTokenHolder(address holder) internal {
    uint256 holderIndexPlusOne = _tokenHolderIndexPlusOne[holder];

    if (balanceOf[holder] > 0) {
      if (holderIndexPlusOne == 0) {
        _tokenHolders.push(holder);
        _tokenHolderIndexPlusOne[holder] = _tokenHolders.length;
      }
      return;
    }

    if (holderIndexPlusOne == 0) {
      return;
    }

    uint256 holderIndex = holderIndexPlusOne - 1;
    uint256 lastIndex = _tokenHolders.length - 1;

    if (holderIndex != lastIndex) {
      address lastHolder = _tokenHolders[lastIndex];
      _tokenHolders[holderIndex] = lastHolder;
      _tokenHolderIndexPlusOne[lastHolder] = holderIndexPlusOne;
    }

    _tokenHolders.pop();
    _tokenHolderIndexPlusOne[holder] = 0;
  }

  function _sendEth(address payable dest, uint256 amount) internal {
    if (amount == 0) {
      return;
    }

    (bool success, ) = dest.call{ value: amount }("");
    require(success);
  }
}
