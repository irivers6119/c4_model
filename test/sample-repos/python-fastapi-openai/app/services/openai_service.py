from openai import AsyncOpenAI
import logging
from typing import List, Dict, Any, AsyncGenerator
import json
from datetime import datetime

from app.core.config import settings
from app.models.chat import ChatMessage, ChatCompletion, ChatHistory

logger = logging.getLogger(__name__)

class OpenAIService:
    """
    Service for interacting with OpenAI's Chat GPT API
    """
    
    def __init__(self):
        self.client = AsyncOpenAI(api_key=settings.openai_api_key)
        self.model = settings.openai_model
        self.max_tokens = settings.openai_max_tokens
        self.temperature = settings.openai_temperature
        
    async def validate_api_key(self) -> bool:
        """
        Validate OpenAI API key by making a test request
        """
        try:
            models = await self.client.models.list()
            logger.info(f"OpenAI API key validated. Available models: {len(models.data)}")
            return True
        except Exception as e:
            logger.error(f"Failed to validate OpenAI API key: {e}")
            raise ValueError("Invalid OpenAI API key")
    
    async def chat_completion(
        self,
        messages: List[ChatMessage],
        user_id: str = None,
        **kwargs
    ) -> ChatCompletion:
        """
        Generate chat completion using OpenAI GPT
        """
        try:
            # Convert messages to OpenAI format
            openai_messages = [
                {
                    "role": msg.role,
                    "content": msg.content
                }
                for msg in messages
            ]
            
            # Add system message if not present
            if not any(msg["role"] == "system" for msg in openai_messages):
                openai_messages.insert(0, {
                    "role": "system",
                    "content": "You are a helpful AI assistant."
                })
            
            # Make API call to OpenAI
            response = await self.client.chat.completions.create(
                model=kwargs.get("model", self.model),
                messages=openai_messages,
                max_tokens=kwargs.get("max_tokens", self.max_tokens),
                temperature=kwargs.get("temperature", self.temperature),
                user=user_id
            )
            
            # Extract response data
            choice = response.choices[0]
            assistant_message = choice.message.content
            
            # Log usage
            usage = response.usage
            logger.info(
                f"OpenAI API call completed. "
                f"Tokens used: {usage.total_tokens} "
                f"(prompt: {usage.prompt_tokens}, "
                f"completion: {usage.completion_tokens})"
            )
            
            # Create response object
            completion = ChatCompletion(
                id=response.id,
                model=response.model,
                message=ChatMessage(
                    role="assistant",
                    content=assistant_message
                ),
                usage={
                    "prompt_tokens": usage.prompt_tokens,
                    "completion_tokens": usage.completion_tokens,
                    "total_tokens": usage.total_tokens
                },
                finish_reason=choice.finish_reason,
                created_at=datetime.fromtimestamp(response.created)
            )
            
            return completion
            
        except Exception as e:
            logger.error(f"OpenAI API error: {e}")
            raise Exception(f"Failed to generate chat completion: {str(e)}")
    
    async def stream_chat_completion(
        self,
        user_id: str,
        message: str,
        conversation_history: List[ChatMessage] = None,
        **kwargs
    ) -> AsyncGenerator[str, None]:
        """
        Stream chat completion for real-time responses
        """
        try:
            # Prepare messages
            messages = conversation_history or []
            messages.append(ChatMessage(role="user", content=message))
            
            # Convert to OpenAI format
            openai_messages = [
                {
                    "role": msg.role,
                    "content": msg.content
                }
                for msg in messages
            ]
            
            # Add system message if not present
            if not any(msg["role"] == "system" for msg in openai_messages):
                openai_messages.insert(0, {
                    "role": "system",
                    "content": "You are a helpful AI assistant."
                })
            
            # Stream response
            stream = await self.client.chat.completions.create(
                model=kwargs.get("model", self.model),
                messages=openai_messages,
                max_tokens=kwargs.get("max_tokens", self.max_tokens),
                temperature=kwargs.get("temperature", self.temperature),
                user=user_id,
                stream=True
            )
            
            async for chunk in stream:
                if chunk.choices[0].delta.content is not None:
                    content = chunk.choices[0].delta.content
                    yield content
                    
        except Exception as e:
            logger.error(f"OpenAI streaming error: {e}")
            yield f"Error: {str(e)}"
    
    async def get_embeddings(self, texts: List[str]) -> List[List[float]]:
        """
        Generate embeddings for text using OpenAI's embedding model
        """
        try:
            response = await self.client.embeddings.create(
                model="text-embedding-3-small",
                input=texts
            )
            
            embeddings = [data.embedding for data in response.data]
            
            logger.info(f"Generated embeddings for {len(texts)} texts")
            return embeddings
            
        except Exception as e:
            logger.error(f"OpenAI embeddings error: {e}")
            raise Exception(f"Failed to generate embeddings: {str(e)}")
    
    async def moderate_content(self, text: str) -> Dict[str, Any]:
        """
        Check content for policy violations using OpenAI moderation
        """
        try:
            response = await self.client.moderations.create(input=text)
            
            result = response.results[0]
            
            return {
                "flagged": result.flagged,
                "categories": result.categories.model_dump(),
                "category_scores": result.category_scores.model_dump()
            }
            
        except Exception as e:
            logger.error(f"OpenAI moderation error: {e}")
            return {"flagged": False, "error": str(e)}
    
    async def summarize_conversation(
        self,
        messages: List[ChatMessage],
        max_summary_tokens: int = 200
    ) -> str:
        """
        Generate a summary of a conversation
        """
        try:
            # Create conversation text
            conversation_text = "\n".join([
                f"{msg.role.title()}: {msg.content}"
                for msg in messages
            ])
            
            # Create summarization prompt
            summary_messages = [
                {
                    "role": "system",
                    "content": "Summarize the following conversation concisely, capturing the main topics and key points discussed."
                },
                {
                    "role": "user",
                    "content": f"Conversation to summarize:\n\n{conversation_text}"
                }
            ]
            
            response = await self.client.chat.completions.create(
                model=self.model,
                messages=summary_messages,
                max_tokens=max_summary_tokens,
                temperature=0.3
            )
            
            summary = response.choices[0].message.content
            logger.info("Generated conversation summary")
            
            return summary
            
        except Exception as e:
            logger.error(f"Conversation summarization error: {e}")
            return "Unable to generate summary"
    
    async def analyze_sentiment(self, text: str) -> Dict[str, Any]:
        """
        Analyze the sentiment of text using OpenAI
        """
        try:
            response = await self.client.chat.completions.create(
                model=self.model,
                messages=[
                    {
                        "role": "system",
                        "content": "Analyze the sentiment of the given text. Respond with a JSON object containing 'sentiment' (positive/negative/neutral), 'confidence' (0-1), and 'explanation'."
                    },
                    {
                        "role": "user",
                        "content": text
                    }
                ],
                max_tokens=150,
                temperature=0.1
            )
            
            result_text = response.choices[0].message.content
            
            try:
                sentiment_data = json.loads(result_text)
                return sentiment_data
            except json.JSONDecodeError:
                # Fallback if JSON parsing fails
                return {
                    "sentiment": "neutral",
                    "confidence": 0.5,
                    "explanation": result_text
                }
                
        except Exception as e:
            logger.error(f"Sentiment analysis error: {e}")
            return {
                "sentiment": "neutral",
                "confidence": 0.0,
                "error": str(e)
            }
