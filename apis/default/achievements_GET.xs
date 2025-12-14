// Return achievements for the authenticated user and global achievement definitions
query achievements verb=GET {
  api_group = "Default"
  auth = "user"

  input {
  }

  stack {
    // Return user's earned achievements
    db.query achievements {
      where = $db.achievements.user_id == $auth.id
      return = {type: "list"}
    } as $user_achievements
  
    // Also return achievement definitions (if stored in the achievements table with no user_id)
    db.query achievements {
      where = $db.achievements.user_id == null
      return = {type: "list"}
    } as $definitions
  
    var $result {
      value = {earned: $user_achievements, definitions: $definitions}
    }
  }

  response = $result
}