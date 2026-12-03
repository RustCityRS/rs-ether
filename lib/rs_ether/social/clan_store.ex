defmodule RsEther.Social.ClanStore do
  @moduledoc """
  Reads the clan a player belongs to from rs-db's clan tables (`clans`,
  `clan_members`). Reads degrade like the other stores: while the database is
  down or the tables are missing, nobody is in a clan.
  """
  alias RsEther.{Repo, Store}

  @reads [DBConnection.ConnectionError, Postgrex.Error]

  @doc """
  The player's clan as `%{hash, name, rank_talk, rank_kick, rank}` (`hash` is
  the clan's id, which names its channel; `rank` is the player's own), or nil
  if they are in none.
  """
  def of_player(user37) do
    Store.degrade(
      "read a player's clan",
      nil,
      fn ->
        case Repo.query!(
               """
               SELECT c.id, c.name, c.rank_talk, c.rank_kick, m.rank
               FROM players p
               JOIN clan_members m ON m.player_id = p.id
               JOIN clans c ON c.id = m.clan_id
               WHERE p.name_hash = $1
               """,
               [user37]
             ) do
          %{rows: [[id, name, talk, kick, rank]]} ->
            %{hash: id, name: name, rank_talk: talk, rank_kick: kick, rank: rank}

          %{rows: []} ->
            nil
        end
      end,
      @reads
    )
  end
end
