// User partnerships for accountability
table accountability_partners {
  auth = false

  schema {
    // Primary key
    int id
  
    // Requestor user id
    int user_id {
      table = ""
    }
  
    // Partner user id
    int partner_id {
      table = ""
    }
  
    // Request status
    enum status {
      values = ["pending", "accepted", "blocked"]
    }
  
    timestamp requested_at?=now
    timestamp accepted_at?
  }

  index = [
    {type: "primary", field: [{name: "id"}]}
    {
      type : "btree|unique"
      field: [{name: "user_id"}, {name: "partner_id"}]
    }
    {type: "btree", field: [{name: "partner_id", op: "asc"}]}
  ]
}