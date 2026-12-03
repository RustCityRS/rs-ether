defmodule RsEther.Social.ClanLoginTest do
  use RsEther.SessionCase

  @owner 31001
  @recruit 31002
  @stranger 31003

  setup do
    player(@owner, "Owner")
    player(@recruit, "Recruit")
    player(@stranger, "Stranger")

    %{rows: [[clan]]} =
      Repo.query!("INSERT INTO clans (name, rank_talk, rank_kick) VALUES ('The Spoons', 0, 100) RETURNING id")

    for {hash, rank} <- [{@owner, 126}, {@recruit, 0}] do
      Repo.query!(
        "INSERT INTO clan_members (player_id, clan_id, rank) SELECT id, $2, $3 FROM players WHERE name_hash = $1",
        [hash, clan, rank]
      )
    end

    %{clan: clan}
  end

  test "a clan member's login puts them in their clan's channel at their rank", %{clan: clan} do
    owner = start_named_session(@owner, display: "Owner")
    assert_receive {:rust_msg, {:clan_channel, @owner, true, view}}, 1000
    assert %{name: "The Spoons", rank_talk: 0, rank_kick: 100, users: [%{name: "Owner", rank: 126}]} = view

    start_named_session(@recruit, display: "Recruit")
    assert_receive {:rust_msg, {:clan_delta, @owner, true, ^clan, _, [{:add, "Recruit", 1, 0}]}}, 1000

    assert_receive {:rust_msg, {:clan_channel, @recruit, true, %{users: [%{name: "Owner"}, %{name: "Recruit"}]}}},
                   1000

    GenServer.cast(owner, {:clan_say, true, 0, 0, <<5>>})
    assert_receive {:rust_msg, {:clan_message, @recruit, true, _, 0, 0, "Owner", <<5>>}}, 1000
  end

  test "a player in no clan is put in no channel" do
    start_named_session(@stranger, display: "Stranger")
    refute_receive {:rust_msg, {:clan_channel, @stranger, _, _}}, 300
  end

  test "an unnamed session joins no clan channel" do
    start_session(@owner)
    refute_receive {:rust_msg, {:clan_channel, @owner, _, _}}, 300
  end
end
