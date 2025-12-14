table twitter_oauth_session {
  auth = false

  schema {
    int id
    timestamp created_at?=now
    text? oauth_token? filters=trim
    text oauth_token_secret? filters=trim
  }

  index = [
    {type: "primary", field: [{name: "id"}]}
    {type: "gin", field: [{name: "xdo", op: "jsonb_path_op"}]}
    {type: "btree", field: [{name: "created_at", op: "desc"}]}
    {
      type : "btree|unique"
      field: [{name: "oauth_token", op: "asc"}]
    }
  ]
}