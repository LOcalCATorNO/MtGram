use serde_json::{Value, json};
use std::collections::{BTreeMap, HashMap, HashSet};

const PAGE_SIZE: usize = 50;

#[derive(Default)]
pub struct Chats {
    pub selected: i64,
    pub history_generation: u64,
    pub loading: bool,
    rows: HashMap<i64, Chat>,
    messages: BTreeMap<i64, Value>,
    viewed: HashSet<i64>,
}

#[derive(Default)]
struct Chat {
    title: String,
    order: i64,
    unread: u64,
}

impl Chats {
    pub fn select(&mut self, id: i64) -> Option<Value> {
        self.rows.get(&id)?;
        self.selected = id;
        self.messages.clear();
        self.viewed.clear();
        self.loading = true;
        self.history_generation += 1;
        Some(json!({
            "@type": "getChatHistory", "chat_id": id, "from_message_id": 0,
            "offset": 0, "limit": PAGE_SIZE, "only_local": false,
            "@extra": {"history": self.history_generation}
        }))
    }

    pub fn title(&self) -> &str {
        self.rows.get(&self.selected).map_or("", |row| &row.title)
    }

    pub fn rows(&self) -> Value {
        let mut rows: Vec<_> = self.rows.iter().filter(|(_, row)| row.order != 0).collect();
        rows.sort_unstable_by_key(|(id, row)| (std::cmp::Reverse(row.order), **id));
        Value::Array(rows.into_iter().take(PAGE_SIZE).map(|(id, row)| json!({
            "id": id.to_string(), "title": row.title, "unread": row.unread
        })).collect())
    }

    pub fn messages(&self) -> Value {
        Value::Array(self.messages.values().cloned().collect())
    }

    pub fn mark_visible(&mut self, chat_id: i64, visible: Vec<String>) -> Option<Value> {
        if self.selected != chat_id || chat_id == 0 {
            return None;
        }
        let ids: Vec<_> = visible.into_iter().take(PAGE_SIZE * 2)
            .filter_map(|id| id.parse::<i64>().ok())
            .filter(|id| self.messages.contains_key(id) && self.viewed.insert(*id))
            .collect();
        (!ids.is_empty()).then(|| json!({
            "@type": "viewMessages", "chat_id": chat_id, "message_ids": ids,
            "source": {"@type": "messageSourceChatHistory"}, "force_read": false
        }))
    }

    pub fn update(&mut self, event: &Value) -> bool {
        let kind = event["@type"].as_str().unwrap_or_default();
        let chat = &event["chat"];
        if kind == "updateNewChat" || kind == "chat" {
            let chat = if kind == "chat" { event } else { chat };
            let Some(id) = chat["id"].as_i64() else { return false };
            self.rows.insert(id, Chat {
                title: chat["title"].as_str().unwrap_or_default().into(),
                order: main_order(&chat["positions"]).unwrap_or(0),
                unread: chat["unread_count"].as_u64().unwrap_or_default(),
            });
            return true;
        }
        match kind {
            "updateChatPosition" | "updateChatLastMessage" | "updateChatTitle" | "updateChatReadInbox" => {
                let Some(row) = event["chat_id"].as_i64().and_then(|id| self.rows.get_mut(&id)) else {
                    return false;
                };
                match kind {
                    "updateChatTitle" => row.title = event["title"].as_str().unwrap_or_default().into(),
                    "updateChatReadInbox" => row.unread = event["unread_count"].as_u64().unwrap_or_default(),
                    "updateChatLastMessage" => row.order = main_order(&event["positions"]).unwrap_or(0),
                    _ => {
                        let position = &event["position"];
                        if position["list"]["@type"] != "chatListMain" { return false; }
                        row.order = position_order(position);
                    }
                }
                true
            }
            "messages" if event["@extra"]["history"].as_u64() == Some(self.history_generation) => {
                self.loading = false;
                if let Some(messages) = event["messages"].as_array() {
                    for message in messages {
                        self.add_message(message);
                    }
                }
                true
            }
            "updateNewMessage" | "updateMessageSendSucceeded" | "updateMessageSendFailed" => {
                let message = &event["message"];
                if message["chat_id"].as_i64() != Some(self.selected) { return false; }
                if let Some(old) = event["old_message_id"].as_i64() {
                    self.messages.remove(&old);
                }
                self.add_message(message)
            }
            "message" => self.add_message(event),
            "updateMessageContent" if event["chat_id"].as_i64() == Some(self.selected) => {
                let Some(row) = event["message_id"].as_i64().and_then(|id| self.messages.get_mut(&id))
                    else { return false; };
                row["text"] = message_text(&event["new_content"]).into();
                true
            }
            "updateDeleteMessages" if event["chat_id"].as_i64() == Some(self.selected)
                && event["is_permanent"] == true => {
                let Some(ids) = event["message_ids"].as_array() else { return false; };
                ids.iter().filter_map(Value::as_i64).fold(false, |changed, id| {
                    self.messages.remove(&id).is_some() || changed
                })
            }
            _ => false,
        }
    }

    fn add_message(&mut self, message: &Value) -> bool {
        if message["chat_id"].as_i64() != Some(self.selected) || self.selected == 0 {
            return false;
        }
        let Some(id) = message["id"].as_i64() else { return false; };
        let delivery = match message["sending_state"]["@type"].as_str() {
            Some("messageSendingStatePending") => "pending",
            Some("messageSendingStateFailed") => "failed",
            _ => "",
        };
        let row = json!({
            "id": id.to_string(), "text": message_text(&message["content"]),
            "out": message["is_outgoing"].as_bool().unwrap_or(false), "delivery": delivery
        });
        if self.messages.get(&id) == Some(&row) {
            return false;
        }
        self.messages.insert(id, row);
        while self.messages.len() > PAGE_SIZE * 2 {
            if let Some((old, _)) = self.messages.pop_first() {
                self.viewed.remove(&old);
            }
        }
        true
    }
}

fn main_order(positions: &Value) -> Option<i64> {
    positions.as_array()?.iter().find(|pos| pos["list"]["@type"] == "chatListMain")
        .map(position_order)
}

fn position_order(position: &Value) -> i64 {
    position["order"].as_i64()
        .or_else(|| position["order"].as_str()?.parse().ok()).unwrap_or_default()
}

fn message_text(content: &Value) -> &str {
    match content["@type"].as_str() {
        Some("messageText") => content["text"]["text"].as_str().unwrap_or_default(),
        Some("messagePhoto") => "Фотография",
        Some("messageVideo") => "Видео",
        Some("messageVoiceNote") => "Голосовое сообщение",
        Some("messageSticker") => "Стикер",
        Some("messageDocument") => "Файл",
        _ => "Вложение или служебное сообщение",
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn history_response_for_another_selection_is_ignored() {
        let mut chats = Chats::default();
        for id in [1, 2] {
            chats.update(&json!({"@type": "updateNewChat", "chat": {"id": id, "title": "Synthetic"}}));
        }
        chats.select(1);
        chats.select(2);
        let stale = json!({"@type": "messages", "@extra": {"history": 1}, "messages": []});
        assert!(!chats.update(&stale));
        assert!(chats.loading);
        let fresh = json!({"@type": "messages", "@extra": {"history": 2}, "messages": [
            {"id": 5, "chat_id": 2, "content": {"@type": "messageText", "text": {"text": "Test"}}}
        ]});
        assert!(chats.update(&fresh));
        assert!(!chats.loading);
        assert_eq!(chats.messages()[0]["text"], "Test");
    }
}
