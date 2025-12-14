// Messages exchanged between partners
table encouragements {
  auth = false

  schema {
    // Primary key
    int id
  
    // Sender id
    int from_user {
      table = ""
    }
  
    // Receiver id
    int to_user {
      table = ""
    }
  
    // Optional related habit
    int? habit_id {
      table = "habits"
    }
  
    // Encouragement message
    text message filters=trim
  
    timestamp sent_at?=now
  }

  index = [
    {type: "primary", field: [{name: "id"}]}
    {type: "btree", field: [{name: "to_user", op: "asc"}]}
    {type: "btree", field: [{name: "from_user", op: "asc"}]}
  ]
}