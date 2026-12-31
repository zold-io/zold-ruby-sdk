# frozen_string_literal: true

# SPDX-FileCopyrightText: Copyright (c) 2018-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

require 'minitest/autorun'
require 'webmock/minitest'
require_relative '../../lib/zold/wts'

# Redirect handling tests.
# Copyright:: Copyright (c) 2018-2026 Yegor Bugayenko
# License:: MIT
class TestWTSRedirects < Minitest::Test
  def setup
    WebMock.disable_net_connect!
    @wts = Zold::WTS.new('fixture-key')
  end

  def test_rejects_redirected_balance
    stub_request(:get, 'https://wts.zold.io/balance').to_return(status: 302, body: '')

    assert_equal('Unexpected response code 302', assert_raises(RuntimeError) { @wts.balance }.message)
  end

  def test_rejects_redirected_rate
    stub_request(:get, 'https://wts.zold.io/usd_rate').to_return(status: 302, body: '')

    assert_equal('Unexpected response code 302', assert_raises(RuntimeError) { @wts.usd_rate }.message)
  end

  def test_rejects_redirected_wallet_id
    stub_request(:get, 'https://wts.zold.io/id').to_return(status: 302, body: '0000000000000000')

    assert_equal('Unexpected response code 302', assert_raises(RuntimeError) { @wts.id }.message)
  end

  def test_rejects_redirected_transactions
    stub_request(:get, %r{https://wts\.zold\.io/find\?.*}).to_return(status: 302, body: '')

    assert_equal('Unexpected response code 302', assert_raises(RuntimeError) { @wts.find(details: 'fixture') }.message)
  end

  def test_accepts_job_statuses
    [200, 302].each do |status|
      stub_request(:get, 'https://wts.zold.io/pull')
        .to_return(status: status, headers: { 'X-Zold-Job' => 'pull-fixture' })
      stub_request(:post, 'https://wts.zold.io/do-pay')
        .to_return(status: status, headers: { 'X-Zold-Job' => 'pay-fixture' })
      stub_request(:post, 'https://wts.zold.io/do-zld-to-btc')
        .to_return(status: status, headers: { 'X-Zold-Job' => 'sell-fixture' })

      assert_equal('pull-fixture', @wts.pull)
      assert_equal('pay-fixture', @wts.pay('fixture', 'fixture', '0.5', 'fixture'))
      assert_equal('sell-fixture', @wts.sell('fixture', 'fixture', '0.5'))
    end
  end

  def test_preserves_server_error
    stub_request(:get, 'https://wts.zold.io/balance')
      .to_return(status: 302, headers: { 'X-Zold-Error' => 'fixture-error' })

    assert_equal('fixture-error', assert_raises(RuntimeError) { @wts.balance }.message)
  end

  def test_requires_job_header
    stub_request(:get, 'https://wts.zold.io/pull').to_return(status: 302)

    assert_equal('Job ID is not returned, for some reason', assert_raises(RuntimeError) { @wts.pull }.message)
  end
end
